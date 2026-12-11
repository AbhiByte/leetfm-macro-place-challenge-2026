#!/bin/bash
set -euo pipefail
trial=test/diagnostic/failing_path_trial
run() {
    docker run --rm -e DESIGN -e EXPERIMENT=electrical75 -v "$PWD/work:/work" -v "$PWD/source:/source:ro" -v "$PWD/$trial:/trial:ro" openroad/orfs@sha256:28d98a8139c5091ea04ea367f86bf49bc197ec943e0a3c72cc8c7f141e8df9a9 /OpenROAD-flow-scripts/tools/install/OpenROAD/bin/openroad -threads 2 -exit "/trial/$1.tcl" 2>&1 | tee "work/$1.log"
}
run repair
run balance
run guard_balance
python3 "$trial/select_eco.py" work/score-baseline work/score-noop work/score-balanced | tee work/verdict.log
