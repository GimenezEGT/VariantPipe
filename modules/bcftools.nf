process VARIANT_CALLING {
    tag "$amostra"
    conda 'bioconda::bcftools=1.20'
    publishDir "${params.outdir}/variantes", mode:'copy'

    input:
    tuple val(amostra), path(bam), path(bai)
    tuple path(fasta), path(index)

    output:
    tuple val(amostra), path("${amostra}.vcf.gz"), emit: vcf

    script:
    """
    bcftools mpileup -f ${fasta} ${bam} | bcftools call -mv -Oz -o ${amostra}.vcf.gz
    """
}