read_db /work/cts.odb
set block [ord::get_db_block]
set file [open /work/master-rows.tsv w]
foreach row [$block getRows] {
    set b [$row getBBox]
    puts $file [join [list [$b xMin] [$b yMin] [$b xMax] [$b yMax] [[$row getSite] getWidth]] "\t"]
}
close $file
set file [open /work/instances.tsv w]
puts $file "# DBU [$block getDbUnitsPerMicron]"
foreach inst [$block getInsts] {
    set b [$inst getBBox]
    puts $file [join [list [$inst getName] [[$inst getMaster] getName] [$inst getPlacementStatus] [$b xMin] [$b yMin] [$b xMax] [$b yMax]] "\t"]
}
close $file
