process BWA_INDEX {
    tag "$fasta"
    conda 'bioconda::bwa=0.7.18 bioconda::samtools=1.20'
    publishDir "${params.outdir}/ref", mode: 'copy'
    
    input:
    path fasta

    output:
    tuple path(fasta), path ("${fasta}.*"), emit: index

    script:
    """
    bwa index ${fasta}
    samtools faidx ${fasta}
    """
}