set ng /source/Enablements/NanGate45
read_lef $ng/lef/NangateOpenCellLibrary.tech.lef
read_lef $ng/lef/NangateOpenCellLibrary.macro.mod.lef
read_lef $ng/lef/fakeram45_256x16.lef
read_liberty $ng/lib/NangateOpenCellLibrary_typical.lib
read_liberty $ng/lib/fakeram45_256x16.lib
read_def /work/$::env(ARM)/placement.def
read_sdc /source/Flows/NanGate45/ariane133/constraints/ariane.sdc
set_wire_rc -signal -layer metal3
set_wire_rc -clock -layer metal5
global_placement -density 0.75
detailed_placement
check_placement
if {[info exists ::env(WITH_CTS)] && $::env(WITH_CTS) eq "1"} {
    estimate_parasitics -placement
    clock_tree_synthesis -buf_list {CLKBUF_X1 CLKBUF_X2 CLKBUF_X3} -root_buf CLKBUF_X3 -obstruction_aware
    set_propagated_clock [all_clocks]
    detailed_placement
    check_placement
}
set_routing_layers -signal metal2-metal10 -clock metal3-metal10
global_route -congestion_iterations 30 -allow_congestion -congestion_report_file /work/$::env(ARM)/congestion.rpt
estimate_parasitics -global_routing
report_worst_slack -max
report_tns
report_design_area
report_wire_length -global_route -summary
write_db /work/$::env(ARM)/post-grt.odb
detailed_route -output_drc /work/$::env(ARM)/detail.drc -verbose 1
write_db /work/$::env(ARM)/post-drt.odb
if {![design_is_routed] || [detailed_route_num_drvs] != 0} {
    error "Detailed routing has unresolved violations or unrouted nets"
}
define_process_corner -ext_model_index 0 X
extract_parasitics -ext_model_file /OpenROAD-flow-scripts/flow/platforms/nangate45/rcx_patterns.rules
write_spef /work/$::env(ARM)/extracted.spef
read_spef /work/$::env(ARM)/extracted.spef
report_worst_slack -max
report_tns
report_wire_length -detailed_route -summary
report_design_area
exit
