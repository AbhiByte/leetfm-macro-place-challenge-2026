read_db /work/cts.odb
source /trial/load.tcl
estimate_parasitics -placement
global_route -congestion_iterations 30 -allow_congestion
estimate_parasitics -global_routing
report_worst_slack -max -digits 5
global_route -start_incremental
if {[string match "electrical*" $::env(EXPERIMENT)]} {
    repair_design
    detailed_placement
    global_route -end_incremental -allow_congestion
    estimate_parasitics -global_routing
    global_route -start_incremental
}
repair_timing -setup -repair_tns 5 -max_passes 4 -max_iterations 120 -max_repairs_per_pass 8
detailed_placement
check_placement
global_route -end_incremental -allow_congestion
estimate_parasitics -global_routing
write_db /work/repair.odb
