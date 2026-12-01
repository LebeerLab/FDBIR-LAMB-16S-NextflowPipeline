process NANOPLOT_QC { 

    conda 'bioconda::nanoplot'

    input:
    path fastq_files

    output:
    path("*"), emit: out

    script:
    """
    NanoPlot --fastq ${fastq_files.join(' ')} -o .
    """
}
