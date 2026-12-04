
process TIDYTACOS_CREATOR { 

    input:
    path(count_table)
    output:
    path("${tt_objname}"), emit: tt_obj

    script:
    """
    tidytacos_creator.R $count_table
    """
}
