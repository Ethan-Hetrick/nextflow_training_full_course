/*
    SUBWORKFLOW: Preprocessing
    DESCRIPTION: Performs quality assessment and preprocessing of Illumina short reads
*/

include { FASTP                  } from '../../../modules/nf-core/fastp/main'
include { FASTQC                 } from '../../../modules/nf-core/fastqc/main'

workflow PREPROCESSING {

    take:
    ch_reads // channel: [ val(meta), [ fastq_1, fastq_2 ] ]
    adapters // path to adapter FASTA, or an empty value

    main:
    def ch_multiqc_files = channel.empty()

    //
    // MODULE: Run FastQC
    //

    FASTQC(ch_reads)
    ch_multiqc_files = ch_multiqc_files.mix(FASTQC.out.zip.map{ _meta, file -> file })

    //
    // MODULE: fastP
    //

    /* FASTP requires the following input:

           tuple val(meta), path(reads), path(adapter_fasta)
           val   discard_trimmed_pass
           val   save_trimmed_fail
           val   save_merged
    */

    // Map existing reads channel to a new one, add adapter file to tuple
    ch_fastp_reads = ch_reads.map {
        meta, reads -> [ meta, reads, adapters ]
    }

    FASTP ( ch_fastp_reads, false, false, false )
    ch_multiqc_files = ch_multiqc_files.mix(FASTP.out.json.map{ _meta, file -> file })

    emit:
    reads        = FASTP.out.reads           // channel: [ val(meta), [ fastq_1, fastq_2 ] ]
    multiqc      = ch_multiqc_files
}
