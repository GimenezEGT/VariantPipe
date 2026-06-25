> EN

# Variant Pipe

A [Nextflow](https://www.nextflow.io/) pipeline for **variant calling and annotation in microbial genomes**. It starts from an SRA accession (or FASTQ reads) and delivers a functionally annotated VCF — quality control, alignment, calling, and annotation, all chained and **reproducible on any machine**, with dependencies managed automatically via conda.

> **Scope.** This pipeline is designed for **haploid organisms** — bacteria, archaea, viruses, and haploid fungi. This focus is not an accidental limitation: it deliberately determines the tools chosen at each step (see [Design and scope decisions](https://www.google.com/search?q=%23design-and-scope-decisions)). For germline variants of diploid organisms (e.g., humans), the appropriate workflow is different — GATK Best Practices —, and this is not the pipeline for that case.

Demonstrated with *Zaire ebolavirus* data (accession `SRR1553607`, 2014 West African outbreak).

---

## Table of Contents

* [Overview](https://www.google.com/search?q=%23overview)
* [Pipeline flow](https://www.google.com/search?q=%23pipeline-flow)
* [Steps in detail](https://www.google.com/search?q=%23steps-in-detail)
* [Design and scope decisions](https://www.google.com/search?q=%23design-and-scope-decisions)
* [Requirements](https://www.google.com/search?q=%23requirements)
* [Installation](https://www.google.com/search?q=%23installation)
* [Usage](https://www.google.com/search?q=%23usage)
* [Parameters](https://www.google.com/search?q=%23parameters)
* [Required inputs](https://www.google.com/search?q=%23required-inputs)
* [Outputs](https://www.google.com/search?q=%23outputs)
* [Limitations](https://www.google.com/search?q=%23limitations)
* [Troubleshooting](https://www.google.com/search?q=%23troubleshooting)
* [Next steps](https://www.google.com/search?q=%23next-steps)
* [References](https://www.google.com/search?q=%23references)
* [License](https://www.google.com/search?q=%23license)

---

## Overview

Variant Pipe automates a variant genomics workflow for microorganisms:

1. downloads raw reads from an SRA accession;
2. evaluates and improves read quality;
3. aligns the reads against a reference genome;
4. identifies the positions where the sample differs from the reference (variants);
5. annotates each variant with the affected gene and the predicted biological effect.

Two principles guide the project. The first is **reproducibility**: each step declares the exact version of the tool it uses, and Nextflow builds the environments itself — whoever clones the repository gets the same result, without installing anything by hand. The second is **domain suitability**: each tool was chosen because it is the appropriate one for haploid genomes, not for being the most generic possible.

## Pipeline flow

```mermaid
flowchart TD
    SRA([SRA Accession]) --> DL[DOWNLOAD<br/>sra-tools]
    DL --> FP[FASTP<br/>trimming]
    FP --> FQ[FASTQC]
    FQ --> MQ[MULTIQC<br/>aggregated QC]

    REF([FASTA Reference]) --> BI[BWA_INDEX<br/>+ samtools faidx]
    FP --> BM[BWA_MEM<br/>alignment]
    BI --> BM
    BM --> VC[VARIANT_CALLING<br/>bcftools]
    BI --> VC
    GB([GenBank]) --> SE[SNPEFF<br/>annotation]
    VC --> SE
    SE --> OUT([Annotated VCF])

```

The diagram is rendered automatically by GitHub. To generate the actual flowchart from the execution, use `nextflow run main.nf -with-dag pipeline.png`.

## Steps in detail

Each step is an independent module in `modules/`, with its own tool and pinned version.

### 0. Read download — `sra-tools`

Downloads sequencing reads from SRA using the accession number and converts them to paired-end FASTQ. By default, it only downloads the first 10,000 reads (`-X 10000`) for a quick demonstration run; remove this flag to download the full run.

### 1. Quality control — `fastp`, `fastqc`, `multiqc`

`fastp` removes adapters and bad bases, and discards low-quality reads; `fastqc` generates the per-sample report; `multiqc` aggregates everything into a single dashboard. Bad reads produce unreliable alignments and variants — this step is the foundation for the rest.

### 2. Alignment — `bwa`, `samtools`

`bwa index` builds the reference index (once, reused by all samples); `bwa mem` maps the processed reads; `samtools sort`/`index` produces a sorted and indexed BAM. The reference `samtools faidx` is also generated here, because variant calling requires the `.fai` index alongside the FASTA.

### 3. Variant calling — `bcftools`

`bcftools mpileup` scans the BAM against the reference and counts the bases at each position; `bcftools call -mv` identifies variant sites and saves them in a compressed VCF. Each line is a position where the sample differs from the reference, with depth, quality, and genotype.

### 4. Annotation — `snpeff`

Builds an annotation database from the reference GenBank and annotates each variant with the affected gene and the predicted effect (synonymous, *missense*, *stop gained*, etc.) in the `ANN=` field. It also generates an HTML report with the distribution of effects.

## Design and scope decisions

This section is the heart of the project: the choices below are a direct consequence of the focus on haploid microbial genomes. The "absences" compared to a human germline variant pipeline are deliberate, not oversights.

* **bcftools instead of GATK HaplotypeCaller.** HaplotypeCaller is designed for **diploid** organisms (two copies of each chromosome). Microorganisms are **haploid** — one copy. bcftools (and freebayes) are the appropriate callers for this case, simpler and lighter, without the diploid model that does not apply here.
* **No duplicate marking (MarkDuplicates).** Marking PCR duplicates is standard practice in large-genome *shotgun* sequencing, but in several microbial protocols — especially amplicon and targeted viral sequencing — duplicate removal is unnecessary or even **harmful**, because high repeated coverage is expected, not an artifact. That is why the step is not in the pipeline.
* **snpEff instead of VEP.** Tools like VEP shine with human clinical plugins (dbSNP, REVEL, SpliceAI), which are irrelevant for microorganisms. snpEff builds an annotation database from **any GenBank**, which is exactly what is needed to annotate an arbitrary microbial genome.
* **Non-interactive execution.** The pipeline runs from start to finish without pausing for manual inspection of quality control, consistent with the Nextflow model (unattended, batch execution). The `fastp` filtering already discards bad reads; the quality criteria are applied automatically, not sample by sample.

## Requirements

* [Nextflow](https://www.nextflow.io/) ≥ 26.04
* [Conda](https://docs.conda.io/) (or Mamba)

The bioinformatics tools are installed automatically by the pipeline; **you do not need to install them manually**. Pinned versions:

| Tool | Version |
| --- | --- |
| sra-tools | 3.1.1 |
| fastp | 0.23.4 |
| fastqc | 0.12.1 |
| multiqc | 1.25 |
| bwa | 0.7.18 |
| samtools | 1.20 |
| bcftools | 1.20 |
| snpEff | 5.2 |

## Installation

```bash
git clone https://github.com/GimenezEGT/VariantPipe.git
cd variant-pipe

```

There is nothing to compile. On the first run, Nextflow builds the conda environments for each step (a few minutes); subsequent runs reuse the cache.

## Usage

Demonstration run (default values, Ebola):

```bash
nextflow run main.nf

```

With your own data:

```bash
nextflow run main.nf \
  --accession SRR1553607 \
  --reference reference.fasta \
  --genbank ref.gb \
  --outdir results

```

Add `-resume` to reuse completed steps after a failure or modification.

## Parameters

| Parameter | Description | Default |
| --- | --- | --- |
| `--accession` | SRA accession number to be downloaded | `SRR1553607` |
| `--reference` | Reference genome in FASTA | `AF086833.fasta` |
| `--genbank` | GenBank file of the reference (used in annotation) | `ebola.gb` |
| `--outdir` | Output directory | `results` |

## Required inputs

The user provides three things, all from the **same organism**:

1. **SRA Accession** — the identifier for the read set (e.g., `SRR1553607`).
2. **FASTA Reference** — the genome against which the reads will be aligned.
3. **GenBank** — the annotation of the reference, from which snpEff builds the database.

> **Important:** the chromosome/contig name must be consistent across the reference, GenBank, and VCF. Using a reference and annotation from different organisms will produce empty or incorrect annotations.

The reference and GenBank can be obtained from NCBI. Demonstration example:

```bash
# reference (FASTA)
wget -O reference.fasta "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=nuccore&id=AF086833.2&rettype=fasta&retmode=text"

# annotation (GenBank with sequence)
wget -O ref.gb "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=nuccore&id=AF086833.2&rettype=gbwithparts&retmode=text"

```

## Outputs

Generated in `<outdir>/`:

| Path | Content |
| --- | --- |
| `sra/` | Raw reads downloaded from SRA |
| `fastp/` | Processed reads and fastp reports (JSON/HTML) |
| `fastqc/` | Per-sample quality reports |
| `multiqc/` | Aggregated quality report (`multiqc_report.html`) |
| `ref/` | Reference and its indexes (bwa + `.fai`) |
| `alignment/` | Sorted and indexed BAM |
| `variants/` | VCF with the called variants |
| `annotation/` | Annotated VCF (`ANN=` field) and snpEff summary |

## Limitations

Recorded deliberately — knowing the limits of what you have built is part of building well.

* **Haploid organisms only.** By design (see [Design and scope decisions](https://www.google.com/search?q=%23design-and-scope-decisions)). Do not use for diploid germline variants.
* **Subsampling in the demonstration.** By default, the download only fetches 10,000 reads (`-X 10000`), which generates low depth and low-confidence calls — suitable for demonstrating the flow, not for real analysis. For real usage, remove the flag and filter the VCF by quality/depth (e.g., `bcftools view -e 'QUAL<20 || DP<10'`).
* **Validated with a single sample.** The structure supports multiple samples (just add more accessions), but the pipeline was exercised with one sample.
* **Reference and annotation must match** (see [Required inputs](https://www.google.com/search?q=%23required-inputs)).

## Troubleshooting

* **Failure creating conda environment on first run** — normal; the first run builds the environments. Wait a few minutes.
* **Diagnosing a failed step** — each task runs in an isolated subdirectory in `work/`. The path appears in the error; inside it, `.command.sh` is the executed command and `.command.err` contains the full message (the console truncates it).
* **Empty snpEff annotation** — usually, the chromosome name in the VCF does not match the database. Ensure the reference and GenBank are from the same record.

## Next steps

* **Explicitly haploid calling** — run `bcftools call` with `--ploidy 1` to reinforce the pipeline's focus and correctly model a single allele per site.
* Support for a *samplesheet* for larger batches.
* Optional `samtools flagstat` step to report the mapping rate.
* Execution profiles with containers (Docker/Singularity) in addition to conda.
* Choice of caller via parameter (bcftools/freebayes).

## References

* Demonstration data: *Zaire ebolavirus*, accession [SRR1553607](https://www.ncbi.nlm.nih.gov/sra/SRR1553607) (2014 West African outbreak).
* Reference genome and annotation: NCBI [AF086833.2](https://www.ncbi.nlm.nih.gov/nuccore/AF086833.2).
* Nextflow — Di Tommaso et al., *Nature Biotechnology*, 2017.
* Tools: [fastp](https://github.com/OpenGene/fastp), [FastQC](https://www.bioinformatics.babraham.ac.uk/projects/fastqc/), [MultiQC](https://multiqc.info/), [BWA](https://github.com/lh3/bwa), [samtools / bcftools](https://www.htslib.org/), [snpEff](https://pcingola.github.io/SnpEff/), [sra-tools](https://github.com/ncbi/sra-tools).

## License

Distributed under the MIT license. See `LICENSE` for details.

> PT

# Variant Pipe

Pipeline em [Nextflow](https://www.nextflow.io/) para **chamada e anotação de
variantes em genomas microbianos**. Parte de um acesso SRA (ou de reads em
FASTQ) e entrega um VCF anotado funcionalmente — controle de qualidade,
alinhamento, chamada e anotação, tudo encadeado e **reprodutível em qualquer
máquina**, com as dependências geridas automaticamente via conda.

> **Escopo.** Este pipeline é desenhado para **organismos haploides** — bactérias,
> arqueias, vírus e fungos haploides. Esse foco não é uma limitação acidental: ele
> determina, de forma deliberada, as ferramentas escolhidas em cada etapa (ver
> [Decisões de design](#decisões-de-design-e-escopo)). Para variantes germinativas
> de organismos diploides (ex.: humano), o fluxo adequado é outro — GATK Best
> Practices —, e este não é o pipeline para esse caso.

Demonstrado com dados de *Zaire ebolavirus* (acesso `SRR1553607`, surto da
África Ocidental de 2014).

---

## Sumário

- [Visão geral](#visão-geral)
- [Fluxo do pipeline](#fluxo-do-pipeline)
- [Etapas em detalhe](#etapas-em-detalhe)
- [Decisões de design e escopo](#decisões-de-design-e-escopo)
- [Requisitos](#requisitos)
- [Instalação](#instalação)
- [Uso](#uso)
- [Parâmetros](#parâmetros)
- [Entradas necessárias](#entradas-necessárias)
- [Saídas](#saídas)
- [Limitações](#limitações)
- [Solução de problemas](#solução-de-problemas)
- [Próximos passos](#próximos-passos)
- [Referências](#referências)
- [Licença](#licença)

---

## Visão geral

O Variant Pipe automatiza um fluxo de genômica de variantes para
micro-organismos:

1. baixa as reads brutas a partir de um acesso do SRA;
2. avalia e melhora a qualidade das reads;
3. alinha as reads contra um genoma de referência;
4. identifica as posições onde a amostra difere da referência (variantes);
5. anota cada variante com o gene afetado e o efeito biológico previsto.

Dois princípios guiam o projeto. O primeiro é a **reprodutibilidade**: cada
etapa declara a versão exata da ferramenta que usa, e o Nextflow constrói os
ambientes sozinho — quem clonar o repositório obtém o mesmo resultado, sem
instalar nada à mão. O segundo é a **adequação ao domínio**: cada ferramenta foi
escolhida porque é a apropriada para genomas haploides, não por ser a mais
genérica possível.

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

O diagrama é renderizado automaticamente pelo GitHub. Para gerar o fluxograma
real a partir da execução, use `nextflow run main.nf -with-dag pipeline.png`.

## Etapas em detalhe

Cada etapa é um módulo independente em `modules/`, com sua própria ferramenta e
versão fixada.

### 0. Download das reads — `sra-tools`

Baixa as reads de sequenciamento do SRA a partir do número de acesso e as
converte para FASTQ pareado. Por padrão baixa apenas os primeiros 10.000 reads
(`-X 10000`) para uma execução rápida de demonstração; remova essa flag para
baixar o run completo.

### 1. Controle de qualidade — `fastp`, `fastqc`, `multiqc`

`fastp` remove adaptadores e bases ruins e descarta reads de baixa qualidade;
`fastqc` gera o relatório por amostra; `multiqc` agrega tudo num painel único.
Reads ruins produzem alinhamentos e variantes não confiáveis — esta etapa é o
alicerce do resto.

### 2. Alinhamento — `bwa`, `samtools`

`bwa index` constrói o índice da referência (uma vez, reutilizado por todas as
amostras); `bwa mem` mapeia as reads tratadas; `samtools sort`/`index` produz um
BAM ordenado e indexado. O `samtools faidx` da referência também é gerado aqui,
porque a chamada de variantes precisa do índice `.fai` ao lado do FASTA.

### 3. Chamada de variantes — `bcftools`

`bcftools mpileup` percorre o BAM contra a referência e conta as bases em cada
posição; `bcftools call -mv` identifica os sítios variantes e os grava em VCF
comprimido. Cada linha é uma posição onde a amostra difere da referência, com
profundidade, qualidade e genótipo.

### 4. Anotação — `snpeff`

Constrói um banco de anotação a partir do GenBank da referência e anota cada
variante com o gene afetado e o efeito previsto (sinônima, *missense*, *stop
gained*, etc.) no campo `ANN=`. Também gera um relatório HTML com a distribuição
dos efeitos.

## Decisões de design e escopo

Esta seção é o coração do projeto: as escolhas abaixo são consequência direta do
foco em genomas microbianos haploides. As "ausências" em relação a um pipeline
de variantes humanas germinativas são deliberadas, não esquecimentos.

- **bcftools em vez de GATK HaplotypeCaller.** O HaplotypeCaller é desenhado para
  organismos **diploides** (duas cópias de cada cromossomo). Micro-organismos são
  **haploides** — uma cópia. bcftools (e freebayes) são os chamadores apropriados
  para esse caso, mais simples e mais leves, sem o modelo diploide que não se
  aplica aqui.

- **Sem marcação de duplicatas (MarkDuplicates).** Marcar duplicatas de PCR é
  prática padrão em sequenciamento *shotgun* de genomas grandes, mas em vários
  protocolos microbianos — especialmente amplicon e sequenciamento viral
  direcionado — a remoção de duplicatas é desnecessária ou até **prejudicial**,
  porque a alta cobertura repetida é esperada, não artefato. Por isso a etapa não
  está no pipeline.

- **snpEff em vez de VEP.** Ferramentas como o VEP brilham com plugins clínicos
  humanos (dbSNP, REVEL, SpliceAI), irrelevantes para micro-organismos. O snpEff
  constrói um banco de anotação a partir de **qualquer GenBank**, o que é
  exatamente o necessário para anotar um genoma microbiano arbitrário.

- **Execução não-interativa.** O pipeline roda do início ao fim sem pausa para
  inspeção manual do controle de qualidade, coerente com o modelo do Nextflow
  (execução desacompanhada, em lote). A filtragem do fastp já descarta reads
  ruins; o critério de qualidade é aplicado automaticamente, não amostra a
  amostra.

## Requisitos

- [Nextflow](https://www.nextflow.io/) ≥ 26.04
- [Conda](https://docs.conda.io/) (ou Mamba)

As ferramentas de bioinformática são instaladas automaticamente pelo pipeline;
**você não precisa instalá-las manualmente**. Versões fixadas:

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
git clone https://github.com/GimenezEGT/VariantPipe.git
cd variant-pipe
```

Não há nada a compilar. Na primeira execução o Nextflow constrói os ambientes
conda de cada etapa (alguns minutos); execuções seguintes reutilizam o cache.

## Uso

Execução de demonstração (valores-padrão, Ebola):

```bash
nextflow run main.nf
```

Com dados próprios:

```bash
nextflow run main.nf \
  --accession SRR1553607 \
  --reference referencia.fasta \
  --genbank ref.gb \
  --outdir resultados
```

Acrescente `-resume` para reaproveitar etapas já concluídas após uma falha ou
alteração.

## Parâmetros

| Parâmetro     | Descrição                                          | Padrão            |
|---------------|----------------------------------------------------|-------------------|
| `--accession` | Número de acesso SRA a ser baixado                 | `SRR1553607`      |
| `--reference` | Genoma de referência em FASTA                      | `AF086833.fasta`  |
| `--genbank`   | Arquivo GenBank da referência (usado na anotação)  | `ebola.gb`        |
| `--outdir`    | Diretório de saída                                 | `resultados`      |

## Entradas necessárias

O usuário fornece três coisas, todas do **mesmo organismo**:

1. **Acesso SRA** — o identificador do conjunto de reads (ex.: `SRR1553607`).
2. **Referência FASTA** — o genoma contra o qual as reads serão alinhadas.
3. **GenBank** — a anotação da referência, da qual o snpEff constrói o banco.

> **Importante:** o nome do cromossomo/contig precisa ser consistente entre a
> referência, o GenBank e o VCF. Referência e anotação de organismos diferentes
> produzem anotação vazia ou incorreta.

Referência e GenBank podem ser obtidos do NCBI. Exemplo da demonstração:

```bash
# referência (FASTA)
wget -O referencia.fasta "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=nuccore&id=AF086833.2&rettype=fasta&retmode=text"

# anotação (GenBank com sequência)
wget -O ref.gb "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=nuccore&id=AF086833.2&rettype=gbwithparts&retmode=text"
```

## Saídas

Geradas em `<outdir>/`:

| Caminho        | Conteúdo                                                  |
|----------------|-----------------------------------------------------------|
| `sra/`         | Reads brutas baixadas do SRA                               |
| `fastp/`       | Reads tratadas e relatórios do fastp (JSON/HTML)         |
| `fastqc/`      | Relatórios de qualidade por amostra                       |
| `multiqc/`     | Relatório de qualidade agregado (`multiqc_report.html`)   |
| `ref/`         | Referência e seus índices (bwa + `.fai`)                  |
| `alinhamento/` | BAM ordenado e indexado                                   |
| `variantes/`   | VCF com as variantes chamadas                             |
| `anotacao/`    | VCF anotado (campo `ANN=`) e sumário do snpEff            |

## Limitações

Registradas de forma deliberada — conhecer os limites do que se construiu é
parte de construir bem.

- **Apenas organismos haploides.** Por design (ver
  [Decisões de design](#decisões-de-design-e-escopo)). Não use para variantes
  germinativas diploides.
- **Subamostragem na demonstração.** Por padrão o download pega só 10.000 reads
  (`-X 10000`), o que gera baixa profundidade e chamadas de baixa confiança —
  adequado para demonstrar o fluxo, não para análise real. Para uso real, remova
  a flag e filtre o VCF por qualidade/profundidade (ex.:
  `bcftools view -e 'QUAL<20 || DP<10'`).
- **Validado com uma única amostra.** A estrutura suporta múltiplas amostras
  (basta mais acessos), mas o pipeline foi exercitado com uma amostra.
- **Referência e anotação devem coincidir** (ver
  [Entradas necessárias](#entradas-necessárias)).

## Solução de problemas

- **Falha na criação do ambiente conda na primeira execução** — normal; a
  primeira execução constrói os ambientes. Aguarde alguns minutos.
- **Diagnóstico de uma etapa que falhou** — cada tarefa roda num subdiretório
  isolado em `work/`. O caminho aparece no erro; lá dentro, `.command.sh` é o
  comando executado e `.command.err` traz a mensagem completa (o console trunca).
- **Anotação do snpEff sai vazia** — em geral o nome do cromossomo no VCF não
  corresponde ao do banco. Confira que referência e GenBank são do mesmo registro.

## Próximos passos

- **Chamada explicitamente haploide** — rodar `bcftools call` com `--ploidy 1`,
  para reforçar o foco do pipeline e modelar corretamente um único alelo por
  sítio.
- Suporte a planilha de amostras (*samplesheet*) para lotes maiores.
- Etapa opcional de `samtools flagstat` para reportar a taxa de mapeamento.
- Perfis de execução com contêineres (Docker/Singularity) além do conda.
- Escolha do chamador via parâmetro (bcftools/freebayes).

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
