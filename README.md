# Variant Pipe

Pipeline em [Nextflow](https://www.nextflow.io/) para **chamada e anotação de
variantes** a partir de dados de sequenciamento de nova geração. Parte de um
acesso SRA (ou de reads em FASTQ) e entrega um VCF anotado funcionalmente: controle de qualidade, alinhamento, chamada e anotação, tudo encadeado e
**reprodutível em qualquer máquina**, com as dependências geridas
automaticamente via conda.

Funciona para qualquer organismo a partir da referência e da anotação que você
fornecer. Este repositório vem demonstrado com dados de *Zaire ebolavirus*
(acesso `SRR1553607`, surto da África Ocidental de 2014).

---

## Sumário

- [Visão geral](#visão-geral)
- [Fluxo do pipeline](#fluxo-do-pipeline)
- [Etapas em detalhe](#etapas-em-detalhe)
- [Requisitos](#requisitos)
- [Instalação](#instalação)
- [Uso](#uso)
- [Parâmetros](#parâmetros)
- [Entradas necessárias](#entradas-necessárias)
- [Saídas](#saídas)
- [Como o pipeline foi construído](#como-o-pipeline-foi-construído)
- [Decisões de design e limitações](#decisões-de-design-e-limitações)
- [Solução de problemas](#solução-de-problemas)
- [Próximos passos](#próximos-passos)
- [Referências](#referências)
- [Licença](#licença)

---

## Visão geral

O Variant Pipe automatiza um fluxo padrão de genômica de variantes:

1. baixa as reads brutas a partir de um acesso do SRA;
2. avalia e melhora a qualidade das reads;
3. alinha as reads contra um genoma de referência;
4. identifica as posições onde a amostra difere da referência (variantes);
5. anota cada variante com o gene afetado e o efeito biológico previsto.

O ponto central do projeto é a **reprodutibilidade**: cada etapa declara a
versão exata da ferramenta que usa, e o Nextflow constrói os ambientes
correspondentes sozinho. Quem clonar o repositório obtém o mesmo resultado, sem
instalar nenhuma ferramenta de bioinformática à mão.

## Fluxo do pipeline

```mermaid
flowchart TD
    SRA([Acesso SRA]) --> DL[DOWNLOAD<br/>sra-tools]
    DL --> FP[FASTP<br/>trimagem]
    FP --> FQ[FASTQC]
    FQ --> MQ[MULTIQC<br/>QC agregado]

    REF([Referência FASTA]) --> BI[BWA_INDEX<br/>+ samtools faidx]
    FP --> BM[BWA_MEM<br/>alinhamento]
    BI --> BM
    BM --> VC[VARIANT_CALLING<br/>bcftools]
    BI --> VC
    GB([GenBank]) --> SE[SNPEFF<br/>anotação]
    VC --> SE
    SE --> OUT([VCF anotado])
```

O diagrama acima é renderizado automaticamente pelo GitHub. Para gerar o
fluxograma real a partir da execução, use `nextflow run main.nf -with-dag
pipeline.png`.

## Etapas em detalhe

Cada etapa é um módulo independente em `modules/`, com sua própria ferramenta e
versão fixada.

### 0. Download das reads — `sra-tools`

Baixa as reads de sequenciamento diretamente do SRA a partir do número de acesso
e as converte para FASTQ pareado (`_1` e `_2`). Por padrão baixa apenas os
primeiros 10.000 reads (`-X 10000`) para uma execução rápida de demonstração;
remova essa flag para baixar o run completo.

### 1. Controle de qualidade — `fastp`, `fastqc`, `multiqc`

- **fastp** remove adaptadores e bases de baixa qualidade das extremidades, e
  descarta reads ruins. É o passo que efetivamente *melhora* os dados.
- **fastqc** gera um relatório de qualidade por amostra (qualidade por posição,
  conteúdo de GC, duplicação, etc.).
- **multiqc** agrega os relatórios de todas as amostras num único painel,
  facilitando a inspeção em lote.

Essa etapa é o controle de qualidade que sustenta tudo o que vem depois: reads
ruins produzem alinhamentos e variantes não confiáveis.

### 2. Alinhamento — `bwa`, `samtools`

- **bwa index** constrói o índice da referência (feito uma única vez, reutilizado
  por todas as amostras).
- **bwa mem** mapeia as reads tratadas contra a referência.
- **samtools sort / index** ordena o alinhamento por coordenada e o indexa,
  produzindo um BAM ordenado e indexado — o formato que as etapas seguintes
  consomem.

O `samtools faidx` da referência também é gerado aqui, porque a chamada de
variantes precisa do índice `.fai` ao lado do FASTA.

### 3. Chamada de variantes — `bcftools`

`bcftools mpileup` percorre o BAM contra a referência e conta as bases em cada
posição; `bcftools call -mv` identifica os sítios variantes e os grava em um VCF
comprimido. Cada linha do VCF é uma posição onde a amostra difere da referência,
com profundidade, qualidade e genótipo.

### 4. Anotação — `snpeff`

Constrói um banco de anotação a partir do arquivo GenBank da referência e usa-o
para anotar cada variante com o gene afetado e o efeito previsto (sinônima,
*missense*, *stop gained*, etc.), gravando o resultado no campo `ANN=` do VCF.
Também gera um relatório HTML resumindo a distribuição dos efeitos.

## Requisitos

- [Nextflow](https://www.nextflow.io/) ≥ 26.04
- [Conda](https://docs.conda.io/) (ou Mamba)

Todas as ferramentas de bioinformática são instaladas automaticamente pelo
pipeline; **você não precisa instalá-las manualmente**. As versões fixadas são:

| Ferramenta  | Versão   |
|-------------|----------|
| sra-tools   | 3.1.1    |
| fastp       | 0.23.4   |
| fastqc      | 0.12.1   |
| multiqc     | 1.25     |
| bwa         | 0.7.18   |
| samtools    | 1.20     |
| bcftools    | 1.20     |
| snpEff      | 5.2      |

## Instalação

```bash
git clone https://github.com/<seu-usuario>/variant-pipe.git
cd variant-pipe
```

Não há nada a compilar. Na primeira execução, o Nextflow constrói os ambientes
conda de cada etapa (alguns minutos); execuções seguintes reutilizam o cache.

## Uso

Execução básica, usando os valores-padrão (demonstração com Ebola):

```bash
nextflow run main.nf
```

Execução com dados próprios:

```bash
nextflow run main.nf \
  --accession SRR1553607 \
  --reference referencia.fasta \
  --genbank ref.gb \
  --outdir resultados
```

Para reaproveitar etapas já concluídas após uma falha ou alteração, acrescente
`-resume`.

## Parâmetros

| Parâmetro     | Descrição                                          | Padrão            |
|---------------|----------------------------------------------------|-------------------|
| `--accession` | Número de acesso SRA a ser baixado                 | `SRR1553607`      |
| `--reference` | Genoma de referência em FASTA                      | `AF086833.fasta`  |
| `--genbank`   | Arquivo GenBank da referência (usado na anotação)  | `ebola.gb`        |
| `--outdir`    | Diretório de saída                                 | `resultados`      |

## Entradas necessárias

O usuário fornece três coisas, todas referentes ao **mesmo organismo**:

1. **Acesso SRA** — o identificador do conjunto de reads (ex.: `SRR1553607`).
2. **Referência FASTA** — o genoma contra o qual as reads serão alinhadas.
3. **GenBank** — a anotação da referência, da qual o snpEff constrói o banco.

> **Importante:** o nome do cromossomo/contig precisa ser consistente entre a
> referência, o GenBank e, por consequência, o VCF. Referência e anotação de
> organismos diferentes produzem anotação vazia ou incorreta.

A referência e o GenBank podem ser obtidos do NCBI. Exemplo para a demonstração:

```bash
# referência (FASTA)
wget -O referencia.fasta "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=nuccore&id=AF086833.2&rettype=fasta&retmode=text"

# anotação (GenBank com sequência)
wget -O ref.gb "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=nuccore&id=AF086833.2&rettype=gbwithparts&retmode=text"
```

## Saídas

Geradas em `<outdir>/`:

| Caminho            | Conteúdo                                                       |
|--------------------|---------------------------------------------------------------|
| `sra/`             | Reads brutas baixadas do SRA                                   |
| `fastp/`           | Reads tratadas e relatórios do fastp (JSON/HTML)              |
| `fastqc/`          | Relatórios de qualidade por amostra                           |
| `multiqc/`         | Relatório de qualidade agregado (`multiqc_report.html`)       |
| `ref/`             | Referência e seus índices (bwa + `.fai`)                      |
| `alinhamento/`     | BAM ordenado e indexado                                       |
| `variantes/`       | VCF com as variantes chamadas                                 |
| `anotacao/`        | VCF anotado (campo `ANN=`) e sumário do snpEff                |

## Como o pipeline foi construído

Alguns padrões de Nextflow que estruturam o projeto, úteis para quem for ler ou
estender o código:

- **Modularidade.** Cada ferramenta vive em um arquivo próprio em `modules/`, e
  o `main.nf` apenas importa e conecta os processos. Facilita ler, testar e
  reaproveitar etapas isoladamente.
- **Dados trafegam por *channels*, não por pastas.** Nenhum processo lê do
  diretório de saída; o Nextflow encena (*stages*) os arquivos de entrada dentro
  do diretório de trabalho isolado de cada tarefa. É o que garante isolamento,
  paralelismo e reprodutibilidade.
- **Referência como canal de valor.** O índice da referência é construído uma
  vez e reutilizado por todas as amostras (`.first()`), em vez de ser consumido
  por apenas uma.
- **Dependências fixadas por etapa.** Cada processo declara a versão exata da
  ferramenta; o conjunto é resolvido pelo conda automaticamente. Versões soltas
  quebram com o tempo conforme novas versões são lançadas — fixá-las é o que
  torna o resultado estável.

## Decisões de design e limitações

São registradas aqui de forma deliberada — conhecer os limites do que se
construiu é parte de construir bem.

- **Execução não-interativa.** O pipeline roda do início ao fim sem pausa para
  inspeção manual do controle de qualidade. Isso é coerente com o modelo do
  Nextflow (pensado para execução desacompanhada), mas significa que o analista
  não barra a continuação ao ver QC ruim. Três alternativas possíveis, em ordem
  de sofisticação: (1) separar QC e análise em dois workflows distintos, rodando
  o segundo só após inspeção; (2) implementar um *gate* automático que falha o
  pipeline quando uma métrica de qualidade fica abaixo de um limiar; (3) confiar
  na filtragem do fastp e seguir apenas com as reads que passam. A escolha atual
  é a (3).
- **Subamostragem na demonstração.** Por padrão, o download pega apenas 10.000
  reads (`-X 10000`) para uma execução rápida. Isso gera baixa profundidade e
  chamadas de variante de baixa confiança — adequado para demonstrar o fluxo,
  não para análise real. Para uso real, remova a flag e considere filtrar o VCF
  por qualidade/profundidade (ex.: `bcftools view -e 'QUAL<20 || DP<10'`).
- **Validado com um único organismo e uma única amostra.** A estrutura suporta
  múltiplas amostras (basta fornecer mais acessos), mas o pipeline foi exercitado
  com uma amostra de *Zaire ebolavirus*.
- **Referência e anotação devem coincidir.** Como descrito em
  [Entradas necessárias](#entradas-necessárias).

## Solução de problemas

- **Falha na criação do ambiente conda na primeira execução** — normal; a
  primeira execução constrói os ambientes. Aguarde alguns minutos.
- **Diagnóstico de uma etapa que falhou** — cada tarefa roda em um subdiretório
  isolado dentro de `work/`. O caminho aparece no erro; lá dentro, `.command.sh`
  é o comando executado e `.command.err` traz a mensagem completa (o console
  costuma truncar).
- **Anotação do snpEff sai vazia** — geralmente o nome do cromossomo no VCF não
  corresponde ao do banco. Verifique que referência e GenBank são do mesmo
  registro.

## Próximos passos

- Suporte a planilha de amostras (*samplesheet*) para lotes maiores.
- Etapa opcional de `samtools flagstat` para reportar a taxa de mapeamento.
- Perfis de execução com contêineres (Docker/Singularity) além do conda, para
  reprodutibilidade ainda mais estrita.
- Escolha do chamador de variantes via parâmetro (bcftools/freebayes).

## Referências

- Dados de demonstração: *Zaire ebolavirus*, acesso
  [SRR1553607](https://www.ncbi.nlm.nih.gov/sra/SRR1553607) (surto da África
  Ocidental, 2014).
- Genoma e anotação de referência: NCBI
  [AF086833.2](https://www.ncbi.nlm.nih.gov/nuccore/AF086833.2).
- Nextflow — Di Tommaso et al., *Nature Biotechnology*, 2017.
- Ferramentas: [fastp](https://github.com/OpenGene/fastp),
  [FastQC](https://www.bioinformatics.babraham.ac.uk/projects/fastqc/),
  [MultiQC](https://multiqc.info/), [BWA](https://github.com/lh3/bwa),
  [samtools / bcftools](https://www.htslib.org/),
  [snpEff](https://pcingola.github.io/SnpEff/),
  [sra-tools](https://github.com/ncbi/sra-tools).

## Licença

Distribuído sob a licença MIT. Veja `LICENSE` para detalhes.