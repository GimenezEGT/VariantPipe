process FASTQC {
    conda 'bioconda::fastqc=0.12.1'
    publishDir "${params.outdir}/fastqc", mode: 'copy'

    input:
    tuple val(amostra), path(reads)

    output:
    path "*_fastqc.{html,zip}", emit: fastqc
    
    script:
    """
    fastqc ${reads}
    """
}