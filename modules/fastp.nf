process FASTP {
    conda 'bioconda::fastp=0.23.4'
    publishDir "${params.outdir}/fastp", mode: 'copy'

    input:
    tuple val(amostra), path(reads)

    output:
    tuple val(amostra), path("${amostra}_trim_{1,2}.fastq"), emit:reads

    script:
    """
    fastp -i ${reads[0]} -I ${reads[1]} -o ${amostra}_trim_1.fastq -O ${amostra}_trim_2.fastq
    """
}