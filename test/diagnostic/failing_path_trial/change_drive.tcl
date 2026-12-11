read_db /work/$::env(CHECKPOINT).odb
source /trial/load.tcl
set block [ord::get_db_block]
set fp [open /work/changes.tsv r]
set count 0
while {[gets $fp line] >= 0} {
    lassign [split $line "\t"] name old new weight
    if {$::env(EXPERIMENT) eq "noop"} {continue}
    set inst [$block findInst $name]
    if {$inst eq "NULL" || [[$inst getMaster] getName] ne $old} {error "Invalid STA instance $name"}
    set before {}
    foreach pin [$inst getITerms] {
        set net [$pin getNet]
        if {$net ne "NULL"} {dict set before [[$pin getMTerm] getName] [$net getName]}
    }
    set master [[ord::get_db] findMaster $new]
    if {$master eq "NULL" || ![$inst swapMaster $master]} {error "Cannot replace $name"}
    foreach pin [$inst getITerms] {
        set net [$pin getNet]
        if {$net ne "NULL" && [dict get $before [[$pin getMTerm] getName]] ne [$net getName]} {
            error "Connectivity changed at $name"
        }
    }
    puts "REPLACED $name $old $new $weight"
    incr count
}
close $fp
puts "CELL_CHANGES $count"
detailed_placement
check_placement
write_db /work/changed.odb
