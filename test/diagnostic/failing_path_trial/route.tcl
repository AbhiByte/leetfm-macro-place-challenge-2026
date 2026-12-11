read_db /work/$::env(CHECKPOINT).odb
source /trial/load.tcl
if {$::env(DESIGN) eq "nvdla" && $::env(CHECKPOINT) eq "cts"} { make_tracks }
check_placement
estimate_parasitics -placement
set opts {}
if {$::env(METHOD) eq "critical_route"} { set opts {-critical_nets_percentage 5} }
global_route -congestion_iterations 30 -allow_congestion {*}$opts
estimate_parasitics -global_routing
report_worst_slack -max -digits 5
report_tns -max -digits 5
report_worst_slack -min -digits 5
report_tns -min -digits 5
report_design_area
report_wire_length -global_route -summary
report_checks -path_delay max -slack_max 0 -group_path_count 128 -sort_by_slack -format json > /work/$::env(METHOD)-paths.json
if {$::env(METHOD) eq "baseline"} { write_db /work/guide.odb }
