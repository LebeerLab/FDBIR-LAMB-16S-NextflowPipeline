process SAVONT_ASV { 
    
    conda 'bioconda::savont'
    tag "${sample_id}" 
    label 'SuperHeavy'

    input:
    tuple val(sample_id), path(fastq_file)

    output:
    path("${sample_id}.fasta"), emit: asvs

    script:
    """
    savont asv "$fastq_file" -o $sample_id -t $task.cpus
    mv $sample_id/final_asvs.fasta ${sample_id}.fasta
    """
}