read_db /work/cts.odb
source /trial/load.tcl
set block [ord::get_db_block]
proc inst_pin_map {inst} {
    set pairs {}
    foreach pin [$inst getITerms] {
        set net [$pin getNet]
        set netid disconnected
        if {$net ne "NULL"} {set netid [$net getId]}
        lappend pairs [list [[$pin getMTerm] getName] [[$pin getMTerm] getIoType] $netid]
    }
    return [lsort -index 0 $pairs]
}
set fp [open /work/changes.tsv r]
set count 0
while {[gets $fp line] >= 0} {
    lassign [split $line "\t"] name old new weight
    if {$::env(EXPERIMENT) eq "noop"} {continue}
    set inst [$block findInst $name]
    if {$inst eq "NULL" || [[$inst getMaster] getName] ne $old} {error "Invalid STA instance $name"}
    set before [inst_pin_map $inst]
    set master [[ord::get_db] findMaster $new]
    if {$master eq "NULL" || ![$inst swapMaster $master]} {error "Cannot replace $name"}
    if {$before ne [inst_pin_map $inst]} {error "Pin mapping changed at $name"}
    puts "REPLACED $name $old $new $weight"
    incr count
}
close $fp
puts "CELL_CHANGES $count"
detailed_placement
check_placement
write_db /work/changed.odb
