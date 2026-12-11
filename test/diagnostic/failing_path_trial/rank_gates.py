"""Rank logic gates by their delay contribution on the worst failing setup paths."""

import argparse
from collections import defaultdict
from pathlib import Path
import json
import re


def select(report, lef, limit, per_group=False, synchronous_only=False):
    available = set(re.findall(r"^MACRO\s+(\S+)", lef.read_text(), re.MULTILINE))
    logic = re.compile(r"(AND\d*|OR\d*|AOI\d+|OAI\d+|BUF|INV|MUX\d+|NAND\d+|NOR\d+|XNOR\d+|XOR\d+)_X(\d+)")
    scores = defaultdict(float)
    groups = defaultdict(lambda: defaultdict(float))
    changes = {}
    for path in json.loads(report.read_text())["checks"]:
        if synchronous_only and path["path_group"] != path["target_clock"]:
            continue
        if path["slack"] >= 0:
            continue
        pins = path["source_path"]
        for src, dst in zip(pins, pins[1:]):
            if src["instance"] != dst["instance"]:
                continue
            delay = dst["arrival"] - src["arrival"]
            kind = logic.fullmatch(dst["cell"])
            if delay <= 0 or kind is None:
                continue
            old_strength = int(kind[2])
            for strength in range(old_strength + 1, 2 * old_strength + 1):
                larger = f"{kind[1]}_X{strength}"
                if larger in available:
                    name = dst["instance"]
                    changes[name] = dst["cell"], larger
                    value = delay * -path["slack"] * 1e18
                    scores[name] += value
                    groups[path["path_group"]][name] += value
                    break
    pools = groups.values() if per_group else [scores]
    chosen = {name for pool in pools for name in sorted(pool, key=lambda n: (-pool[n], n))[:limit]}
    return [(name, *changes[name], scores[name]) for name in sorted(chosen)]


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("report", type=Path)
    p.add_argument("lef", type=Path)
    p.add_argument("--limit", type=int, default=16)
    p.add_argument("--per-group", action="store_true")
    p.add_argument("--synchronous-only", action="store_true")
    a = p.parse_args()
    for row in select(a.report, a.lef, a.limit, a.per_group, a.synchronous_only):
        print(*row, sep="\t")
