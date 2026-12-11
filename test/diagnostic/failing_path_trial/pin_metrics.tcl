set ng /source/Enablements/NanGate45
read_db /work/$::env(ARM)-cts.odb
read_liberty $ng/lib/NangateOpenCellLibrary_typical.lib
read_liberty $ng/lib/fakeram45_256x64.lib
read_sdc /source/Flows/NanGate45/nvdla/constraints/NV_NVDLA_partition_c.sdc
set_wire_rc -signal -layer metal3
set_wire_rc -clock -layer metal5
set_propagated_clock [all_clocks]
make_tracks
set_routing_layers -signal metal2-metal10 -clock metal3-metal10
global_route -congestion_iterations 30 -allow_congestion -congestion_report_file /work/$::env(ARM)-congestion.rpt
estimate_parasitics -global_routing
report_worst_slack -max -digits 5
report_tns -max -digits 5
report_worst_slack -min -digits 5
report_tns -min -digits 5
report_design_area
report_wire_length -global_route -summary
report_checks -path_delay max -group_path_count 300 -endpoint_path_count 1 -sort_by_slack -format json > /work/$::env(ARM)-paths.json
report_checks -path_delay min -group_path_count 3 -endpoint_path_count 1 -sort_by_slack -format json > /work/$::env(ARM)-hold.json
set ram_cells [get_cells -hierarchical -filter "ref_name == fakeram45_256x64" *]
puts "TIMING_SRAM_COUNT [llength $ram_cells]"
if {[llength $ram_cells] != 128} {error "Unexpected timing SRAM count"}
report_checks -from $ram_cells -path_delay max -group_path_count 300 -endpoint_path_count 1 -sort_by_slack -format json > /work/$::env(ARM)-fromsram.json
report_checks -to $ram_cells -path_delay max -group_path_count 300 -endpoint_path_count 1 -sort_by_slack -format json > /work/$::env(ARM)-tosram.json
exit
