"""Move same-row combinational cells on failing data paths into vacant sites."""

import bisect
from collections import defaultdict
import json
import math
from pathlib import Path
import re
import sys

work = Path(sys.argv[1])
rows = defaultdict(list)
for line in (work / "master-rows.tsv").read_text().splitlines():
    left, y, right, top, pitch = map(int, line.split())
    rows[y].append((left, right, top, pitch))

row_ys = sorted(rows)
occupied = defaultdict(dict)
instances = {}
aliases = defaultdict(list)
with (work / "instances.tsv").open() as f:
    dbu = int(next(f).split()[-1])
    for line in f:
        name, master, status, *coords = line.rstrip().split("\t")
        left, bottom, right, top = map(int, coords)
        instances[name] = (master, status, left, bottom, right, top)
        aliases[name.replace("\\", "")].append(name)
        index = max(0, bisect.bisect_right(row_ys, bottom) - 1)
        while index < len(row_ys) and row_ys[index] < top:
            y = row_ys[index]
            if any(end > bottom for _, _, end, _ in rows[y]):
                occupied[y][name] = (left, right)
            index += 1

votes = defaultdict(list)
checks = json.loads((work / "baseline-paths.json").read_text())["checks"]
for rank, check in enumerate(checks):
    pins = check["source_path"]
    for i in range(1, len(pins) - 2):
        prev, gate_in, gate_out, following = pins[i - 1 : i + 3]
        name = gate_in["instance"]
        if name != gate_out["instance"] or name in (prev["instance"], following["instance"]):
            continue
        matches = aliases.get(name.replace("\\", ""), [])
        if len(matches) != 1:
            continue
        key = matches[0]
        master, status, *_ = instances[key]
        if status != "PLACED" or not re.fullmatch(
            r"(?:INV|BUF|MUX|AND|OR|NOR|NAND|XOR|XNOR|AOI|OAI|FA|HA)\d*_X\d+", master
        ):
            continue
        # Equalize horizontal length on the arriving and departing timing arcs.
        delta = ((prev["x"] - gate_in["x"]) + (following["x"] - gate_out["x"])) / 2
        votes[key].append((1 / math.sqrt(rank + 1), delta * 1e6 * dbu))

ranked = []
for name, contributions in votes.items():
    weighted_sum = sum(w * dx for w, dx in contributions)
    dx = weighted_sum / sum(w for w, _ in contributions)
    ranked.append((-abs(weighted_sum), name, dx))

selected = []
for _, name, dx in sorted(ranked):
    if len(selected) == 32:
        break
    master, status, x, y, right, top = instances[name]
    width = right - x
    span = next((r for r in rows[y] if r[0] <= x and right <= r[1] and r[2] == top), None)
    if not span:
        continue
    lo, hi, _, pitch = span
    if (x - lo) % pitch:
        continue
    step = min(round(abs(dx) / pitch), int(4.0 * dbu / pitch))
    sign = 1 if dx > 0 else -1
    neighbors = [bounds for cell, bounds in occupied[y].items() if cell != name]
    for sites in range(step, 0, -1):
        new = x + sign * sites * pitch
        if lo <= new and new + width <= hi and all(
            end <= new or start >= new + width for start, end in neighbors
        ):
            occupied[y][name] = (new, new + width)
            selected.append((name, master, x, y, new, sites))
            break

with (work / "moves.tsv").open("w") as out:
    for entry in selected:
        print(*entry, sep="\t", file=out)
print(f"Paths {len(checks)}, candidate cells {len(votes)}, legal moves {len(selected)}")
