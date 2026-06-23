process BWA_MEM {
    tag "$amostra"
    conda 'bioconda::bwa=0.7.18 bioconda::samtools=1.20'
    publishDir "${params.outdir}/alinhamento", mode: 'copy'

    input:
    tuple val(amostra), path(reads)
    tuple path (fasta), path(index)

    output:
    tuple val(amostra), path("${amostra}.sorted.bam"), path("${amostra}.sorted.bam.bai"), emit: bam

    script:
    """
    bwa mem ${fasta} ${reads[0]} ${reads[1]} | samtools sort -o ${amostra}.sorted.bam
    samtools index ${amostra}.sorted.bam
    """
}