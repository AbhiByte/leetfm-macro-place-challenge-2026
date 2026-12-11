set family $::env(DESIGN)
set ng /source/Enablements/NanGate45
read_liberty $ng/lib/NangateOpenCellLibrary_typical.lib
if {$family eq "nvdla"} {
    read_liberty $ng/lib/fakeram45_256x64.lib
    read_sdc /source/Flows/NanGate45/nvdla/constraints/NV_NVDLA_partition_c.sdc
} else {
    read_liberty $ng/lib/fakeram45_256x16.lib
    read_sdc /source/Flows/NanGate45/ariane133/constraints/ariane.sdc
}
set_wire_rc -signal -layer metal3
set_wire_rc -clock -layer metal5
set_propagated_clock [all_clocks]
if {$family eq "nvdla" && [llength [[ord::get_db_block] getTrackGrids]] == 0} { make_tracks }
set_routing_layers -signal metal2-metal10 -clock metal3-metal10
