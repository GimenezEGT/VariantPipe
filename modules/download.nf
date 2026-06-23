process DOWNLOAD {
    tag "$accession"
    conda 'bioconda::sra-tools=3.1.1'
    publishDir "${params.outdir}/sra", mode: 'copy'

    input:
    val accession

    output:
    tuple val(accession), path("${accession}_{1,2}.fastq"), emit: reads

    script:
    """
    fastq-dump --split-files -X 10000 ${accession}
    """
}