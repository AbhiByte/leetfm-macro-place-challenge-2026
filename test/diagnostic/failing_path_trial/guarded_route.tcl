read_db /work/$::env(CHECKPOINT).odb
source /trial/load.tcl
source /trial/measure_eco.tcl
eco::measure /work/score-$::env(METHOD)
if {$::env(METHOD) eq "baseline"} {
    # Preserve the earlier default JSON precision for proposal generation.
    report_checks -path_delay max -slack_max 0 -group_path_count 128 -sort_by_slack -format json > /work/baseline-paths.json
}
