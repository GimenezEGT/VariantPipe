process SNPEFF {
    tag "$amostra"
    conda 'bioconda::snpEff=5.2'
    publishDir "${params.outdir}/anotacoes", mode: 'copy'

    input:
    tuple val(amostra), path(vcf)
    path genbank

    output:
    tuple val(amostra), path("${amostra}.ann.vcf"), emit: vcf
    path "snpEff_summary.html", emit: report

    script:
    """
    # banco de dados do snpEff

    mkdir -p data/ebola
    cp ${genbank} data/ebola/genes.gbk

    # parte do config embutido e acrecenta nosso genoma
    cp \$CONDA_PREFIX/share/snpeff*/snpEff.config snpEff.config
    echo "ebola.genome: Ebola" >> snpEff.config

    #constroi o banco de dados a partir do genbank

    snpEff Build -genbank -v -dataDir \$PWD/data -c snpEff.config -noCheckCds -noCheckProtein ebola

    #anotacao
    snpEff -dataDir \$PWD/data -c snpEff.config ebola ${vcf} >${amostra}.ann.vcf
    """
}