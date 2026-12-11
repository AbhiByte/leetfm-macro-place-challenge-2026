#!/bin/bash
set -euo pipefail
trial=test/diagnostic/failing_path_trial
mkdir -p work/baseline source
url=https://raw.githubusercontent.com/partcleda/MacroPlacement/45a721d01dfe56fc4800b95da52e9b4193b76d04
if [[ $DESIGN == ariane133 ]]; then
    sram=fakeram45_256x16
    files=(Flows/NanGate45/ariane133/{constraints/ariane.sdc,def/Util_51/manual_floorplan.def})
else
    sram=fakeram45_256x64
    files=(Flows/NanGate45/nvdla/{constraints/NV_NVDLA_partition_c.sdc,netlist/NV_NVDLA_partition_c.v,def/NV_NVDLA_partition_c_fp_placed_macros.def})
fi
for f in "${files[@]}" Enablements/NanGate45/lef/{NangateOpenCellLibrary.tech,NangateOpenCellLibrary.macro.mod,"$sram"}.lef Enablements/NanGate45/lib/{NangateOpenCellLibrary_typical,"$sram"}.lib; do
    mkdir -p "source/$(dirname "$f")"
    curl -fsSL --retry 3 "$url/$f" -o "source/$f"
done
run() {
    docker run --rm -e ARM=baseline -e WITH_CTS=1 -e DESIGN -e EXPERIMENT -e CHECKPOINT -e METHOD \
        -v "$PWD/work:/work" -v "$PWD/source:/source:ro" -v "$PWD/$trial:/trial:ro" \
        -v "$PWD/test/diagnostic/nvdla_route:/scripts:ro" \
        openroad/orfs@sha256:28d98a8139c5091ea04ea367f86bf49bc197ec943e0a3c72cc8c7f141e8df9a9 \
        /OpenROAD-flow-scripts/tools/install/OpenROAD/bin/openroad -threads 2 -exit "$1" 2>&1 | tee "work/$2.log"
}
if [[ $DESIGN == ariane133 ]]; then
    cp source/Flows/NanGate45/ariane133/def/Util_51/manual_floorplan.def work/baseline/placement.def
    patch work/baseline/placement.def "$trial/ariane.patch"
    echo '4bc21ed5367920673ba8c3d02c9e0b86211d2b95310dd68325b9791b8b53c4dc  work/baseline/placement.def' | sha256sum -c -
    if [[ $EXPERIMENT == sensitivity || $EXPERIMENT == *72 ]]; then
        sed 's/global_placement -density 0.75/global_placement -density 0.72/' "$trial/ariane_cts.tcl" > work/ariane_sensitivity.tcl
        run /work/ariane_sensitivity.tcl place
    else
        run /trial/ariane_cts.tcl place
    fi
else
    cp "$trial/nvdla.tsv" work/baseline-macros.tsv
    run /scripts/prepare.tcl import
    if [[ $EXPERIMENT == sensitivity || $EXPERIMENT == *72 ]]; then
        sed 's/global_placement -density 0.75/global_placement -density 0.72/' test/diagnostic/nvdla_route/place.tcl > work/nvdla_sensitivity.tcl
        run /work/nvdla_sensitivity.tcl place
    else
        run /scripts/place.tcl place
    fi
    mv work/baseline-cts.odb work/cts.odb
fi
export CHECKPOINT=cts METHOD=baseline
run /trial/route.tcl baseline
if [[ $EXPERIMENT == gates* || $EXPERIMENT == group* || $EXPERIMENT == sync* || $EXPERIMENT == noop ]]; then
    limit=${EXPERIMENT#gates}
    extra=()
    if [[ $EXPERIMENT == noop ]]; then limit=0; fi
    if [[ $EXPERIMENT == group* ]]; then limit=4; extra=(--per-group); fi
    if [[ $EXPERIMENT == sync* ]]; then limit=16; extra=(--synchronous-only --per-group); fi
    python3 "$trial/rank_gates.py" work/baseline-paths.json source/Enablements/NanGate45/lef/NangateOpenCellLibrary.macro.mod.lef --limit "$limit" "${extra[@]}" > work/changes.tsv
    run /trial/change_drive.tcl changes
    export CHECKPOINT=changed METHOD=$EXPERIMENT
    run /trial/route.tcl "$METHOD"
elif [[ $EXPERIMENT == critical_route ]]; then
    export METHOD=critical_route
    run /trial/route.tcl critical_route
else
    if [[ $EXPERIMENT == nets* ]]; then python3 "$trial/rank_nets.py" work/baseline-paths.json > work/nets.txt; fi
    run /trial/repair.tcl repair
    export METHOD=repaired CHECKPOINT=repair
    run /trial/route.tcl repaired
    if [[ $EXPERIMENT == stage* ]]; then
        python3 "$trial/rank_gates.py" work/repaired-paths.json source/Enablements/NanGate45/lef/NangateOpenCellLibrary.macro.mod.lef --synchronous-only --per-group --limit 16 > work/changes.tsv
        run /trial/change_drive.tcl changes
        export METHOD=staged CHECKPOINT=changed
        run /trial/route.tcl staged
    fi
fi
