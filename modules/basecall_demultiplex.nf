
process DORADO_BASECALL { 

    label 'SuperHeavy'

    input:
    path(pod5dir)

    output:
    path("*_calls.bam"), emit: bam

    script:
    """
    FOLDERNAME=0
    if [[ -d $pod5dir ]]; then
        FOLDERNAME="\$(realpath $pod5dir | xargs basename)"
    elif [[ -f $pod5dir ]]; then
        FOLDERNAME="\$(realpath $pod5dir | xargs dirname | xargs basename)"
    else 
        echo "Given path does not exist: $pod5dir" 1>&2
        exit 1
    fi


    $params.dorado basecaller \
    "$params.dorado_model" \
    "$pod5dir" \
    --kit-name "$params.dorado_kitname" \
    --no-trim \
    --batchsize $params.dorado_batchsize \
     > "\${FOLDERNAME}_calls.bam"
    """

}

process DORADO_DEMULTIPLEX {

    input: 
    path(bam)
    path(samplesheet)

    output: 
    path("*_pass_*.fastq.gz"), emit: fastq_pass
    path("*_fail_*.fastq.gz"), emit: fastq_fail, optional: true
    path("*_unclassified_*.fastq.gz"), emit: fastq_unclassified, optional: true


    script:
    """
    $params.dorado demux \
    --output-dir . \
    --kit-name "$params.dorado_kitname" \
    --threads $task.cpus \
    --sample-sheet "$samplesheet" \
    --emit-fastq \
    "$bam"

    find . -name '*.fastq' | xargs mv -t .
    gzip *.fastq

    """

}
