/*
    SUBWORKFLOW: Mapping
    DESCRIPTION: Performs read alignment and alignment quality assessment of Illumina short reads
*/

include { MINIBWA_MAP        } from '../../../modules/nf-core/minibwa/map/main'
include { MINIBWA_INDEX      } from '../../../modules/nf-core/minibwa/index/main'
include { SAMTOOLS_COVERAGE  } from '../../../modules/nf-core/samtools/coverage/main'
include { SAMTOOLS_FAIDX     } from '../../../modules/nf-core/samtools/faidx/main'

workflow MAPPING {

    take:
    ch_reads     // channel: [ val(meta), [ fastq_1, fastq_2 ] ]
    ch_reference // channel: file(params.reference)

    main:
    // NOTE: getSimpleName() gets the path name without any extension, excluding the parent path (e.g., /refs/reference.fasta -> reference)
    ch_fasta = [ [ id: ch_reference.getSimpleName() ], ch_reference ]
    ch_multiqc_files = channel.empty()

    //
    // MODULE: Create the reference FASTA index with SAMTOOLS_FAIDX
    //

    SAMTOOLS_FAIDX ( [ [ id: ch_reference.getSimpleName() ], ch_reference, [] ], false )

    //
    // MODULE: Create the alignment index with MINIBWA_INDEX
    //

    MINIBWA_INDEX ( ch_fasta )
    ch_index = MINIBWA_INDEX.out.index // channel: tuple val(meta2), path(index)

    //
    // MODULE: Align reads with MINIBWA_MAP
    //

    MINIBWA_MAP ( ch_reads, ch_index, ch_fasta, true )
    ch_bam = MINIBWA_MAP.out.aligned.map{ meta, bam -> [ meta, bam, [] ] }
    ch_samtools_index = SAMTOOLS_FAIDX.out.fai.map{ meta, fai -> [ meta, ch_reference, fai ] }

    //
    // MODULE: Calculate alignment coverage with SAMTOOLS_COVERAGE
    //

    SAMTOOLS_COVERAGE ( ch_bam, ch_samtools_index )
    ch_multiqc_files = ch_multiqc_files.mix(SAMTOOLS_COVERAGE.out.coverage.map{ _meta, file -> file })

    emit:
    bam     = MINIBWA_MAP.out.aligned // channel: [ val(meta), [ bam ] ]
    multiqc = ch_multiqc_files
}
