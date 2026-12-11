read_db /work/repair.odb
source /trial/load.tcl
estimate_parasitics -placement
global_route -congestion_iterations 30 -allow_congestion
estimate_parasitics -global_routing
global_route -start_incremental
repair_timing -hold -hold_margin 0.02 -max_buffer_percent 1 -max_passes 4
detailed_placement
check_placement
global_route -end_incremental -allow_congestion
write_db /work/balanced.odb
