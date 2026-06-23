#!/usr/bin/env nextflow

include { DOWNLOAD } from './modules/download.nf'
include { MULTIQC } from './modules/multiqc.nf'
include { FASTP }    from './modules/fastp.nf'
include { FASTQC }   from './modules/fastqc.nf'
include { BWA_INDEX } from './modules/bwa_index.nf'
include { BWA_MEM } from './modules/bwa_mem.nf'
include { VARIANT_CALLING } from './modules/bcftools.nf'
include { SNPEFF } from './modules/snpeff.nf'

workflow {
    acessos = Channel.of(params.accession)
    reference = Channel.fromPath(params.reference)
    genbank = Channel.fromPath(params.genbank)

    DOWNLOAD(acessos)
    FASTP(DOWNLOAD.out.reads)
    FASTQC(FASTP.out.reads)
    MULTIQC(FASTQC.out.fastqc.collect())

    BWA_INDEX(reference)
    BWA_MEM(FASTP.out.reads, BWA_INDEX.out.index.first())
    VARIANT_CALLING(BWA_MEM.out.bam, BWA_INDEX.out.index.first())
    SNPEFF(VARIANT_CALLING.out.vcf, genbank.first())
}