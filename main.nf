include { DORADO_BASECALL} from './modules/basecall_demultiplex.nf'
include { DORADO_DEMULTIPLEX} from './modules/basecall_demultiplex.nf'
include { NANOPLOT_QC } from './modules/qc_flows.nf'
include { NANOPLOT_QC as NANOPLOT_QC_AFTER } from './modules/qc_flows.nf'
include { FILTLONG_FILTER } from './modules/filtering.nf'
include { CHOPPER_FILTER } from './modules/filtering.nf'
include { EMU_ABUNDANCE } from './modules/emu_abundance.nf'
include { EMU_COMBINATOR } from './modules/emu_abundance.nf'
include { EMU_CHECKDB } from './modules/emu_abundance.nf'
include { TIDYTACOS_CREATOR } from './modules/tidytacos_conversion.nf'
include { TIDYTACOS_QC_CREATOR } from './modules/tidytacos_qc.nf'
include { TIDYTACOS_QC_COMBINATOR } from './modules/tidytacos_qc.nf'
include { NAIVEANALYSIS } from './modules/tidytacos_qc.nf'


workflow {
    def start_point = params.from_tidytacos ? "tidytacos" :
                    params.from_tsv ? "tsv" :
                    params.from_clean_fastq ? "clean_fastq" :
                    params.from_fastq ? "fastq" :
                    "pod5"

    pod5_ch = params.from_pod5 && start_point == "pod5" ? 
            Channel.fromPath(params.from_pod5.tokenize(' ')) : 
            Channel.empty()

    samplesheet_ch = params.from_pod5 && start_point == "pod5" ?
            Channel.fromPath(params.samplesheet) :
            Channel.empty()
              
    fastq_ch = params.from_fastq && start_point == "fastq" ? 
               Channel.fromPath("${params.from_fastq}/*.fastq*")
               .map { fastq ->
                        def id = fastq.name.replaceFirst(/^.*_pass_/, '').replaceFirst(/(_[^_]+){3}\.fastq(\.gz)?$/, '')
                        tuple(id, fastq)
                }: 
               Channel.empty()
               
    clean_fastq_ch = params.from_clean_fastq && start_point == "clean_fastq" ? 
                     Channel.fromPath("${params.from_clean_fastq}/*.fastq") : 
                     Channel.empty()

    tsv_ch = params.from_tsv && start_point == "tsv" ?
             Channel.fromPath("${params.from_tsv}", type: 'dir') : 
             Channel.empty()

    taxons_tsv_ch = params.from_tsv && start_point == "tsv" ?
                    Channel.fromPath("${params.from_tsv}/*abundance.tsv") : 
                    Channel.empty()

    distributions_tsv_ch = params.from_tsv && start_point == "tsv" ?
                           Channel.fromPath("${params.from_tsv}/*distributions.tsv") : 
                           Channel.empty()
        
                     
    tidytacos_ch = params.from_tidytacos && start_point == "tidytacos" ? 
                   Channel.fromPath("${params.from_tidytacos}/*", type: 'dir') : 
                   Channel.empty()

    // dorado batch analyse pod5 files
    bams = DORADO_BASECALL(pod5_ch)
    demux = DORADO_DEMULTIPLEX(bams.bam, samplesheet_ch)

    all_fastq = demux.fastq_pass\
        .flatMap{ files -> files }
        .map { fastq ->
        def id = fastq.name.replaceFirst(/^.*_pass_/, '').replaceFirst(/(_[^_]+){3}\.fastq(\.gz)?$/, '')
        tuple(id, fastq)
        }
        .filter{sample_id, fastq -> sample_id != 'unclassified'}
        .mix(fastq_ch)

    // nanoplot as quality control (before filtering)
    NANOPLOT_QC(
        all_fastq.
        map{ sample_id, fastq -> fastq }
        .collect()
        )

    // use filtlong and chopper to remove any undesirable reads
    // filtlong_filtered_fastq = FILTLONG_FILTER(all_fastq.flatten())
    chopper_filtered_fastq = CHOPPER_FILTER(all_fastq)
    
    all_clean_fastq = chopper_filtered_fastq.filtered.mix(clean_fastq_ch)

    // nanoplot as quality control (for comparison with pre)
    NANOPLOT_QC_AFTER(
        all_clean_fastq
        .map{ sample_id, fastq -> fastq }
        .collect()
        )

    // relative abundance estimation with emudb
    emudb = Channel.fromPath("${params.emu_dbdir}")
    estimation_tsv = EMU_ABUNDANCE(emudb, all_clean_fastq)
    
    // all_taxons_tsv = estimation_tsv.taxons.mix(taxons_tsv_ch)
    all_distributions_tsv = estimation_tsv.distributions.mix(distributions_tsv_ch)

    //counts_per_sample = all_distributions_tsv.taxons.collect()
    //profile = EMU_COMBINATOR(counts_per_sample)

    // TIDYTACOS_CREATOR(combined_tsv.combineddir, params.tt_objname)
    // NAIVEANALYSIS(all_taxons_tsv, all_distributions_tsv, params.tt_objname)

    // ttqc_obj = TIDYTACOS_QC_CREATOR(all_taxons_tsv, all_distributions_tsv, params.tt_objname)

    // all_ttqc_obj = ttqc_obj.mix(tidytacos_ch)
    // TIDYTACOS_QC_COMBINATOR(all_ttqc_obj.collect(), params.tt_objname)

    publish:
      basecalls = bams.bam
      demuxed = all_fastq
      filtered = all_clean_fastq
      nanoplot_before = NANOPLOT_QC.out
      nanoplot_after = NANOPLOT_QC_AFTER.out
      //emu_profile = profile
}

output {
        basecalls { 
                path "fastq" 
                }
        demuxed { 
                path "fastq" 
                }
        filtered { 
                path "fastq_filtered"
                }
        nanoplot_before  { 
                path "nanoplot/before"
        }
        nanoplot_after { 
                path "nanoplot/after"
                }
        // emu_profile {
        //         path "emu"
        // }
}