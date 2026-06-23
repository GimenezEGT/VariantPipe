process MULTIQC {
    conda 'bioconda::multiqc=1.25'
    publishDir "${params.outdir}/multiqc", mode: 'copy'

    input:
    path report_files

    output:
    path "multiqc_report.html"

    script:
    """
    multiqc .
    """
}