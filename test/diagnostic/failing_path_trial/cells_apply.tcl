read_db /work/cts.odb
set block [ord::get_db_block]
if {$::env(DESIGN) eq "nvdla"} { make_tracks }
if {$::env(METHOD) eq "moved"} {
    set file [open /work/moves.tsv]
    while {[gets $file line] >= 0} {
        lassign [split $line "\t"] name master old y target sites
        set inst [$block findInst $name]
        if {$inst eq "NULL" || [$inst getPlacementStatus] ne "PLACED" || [[$inst getMaster] getName] ne $master || [$inst getLocation] ne [list $old $y]} {
            error "Checkpoint differs for $name"
        }
        $inst setLocation $target $y
    }
    close $file
}
check_placement
detailed_placement -incremental
check_placement
write_db /work/$::env(METHOD).odb
set file [open /work/$::env(METHOD)-positions.tsv w]
foreach inst [$block getInsts] {
    set b [$inst getBBox]
    puts $file [join [list [$inst getName] [[$inst getMaster] getName] [$inst getPlacementStatus] [$b xMin] [$b yMin] [$b xMax] [$b yMax]] "\t"]
}
close $file
