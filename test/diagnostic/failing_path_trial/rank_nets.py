"""Select the dominant interconnect on failing paths in each reported path group."""
import json
import sys
from collections import defaultdict

scores = defaultdict(lambda: defaultdict(float))
for path in json.load(open(sys.argv[1]))["checks"]:
    pins = path["source_path"]
    for src, dst in zip(pins, pins[1:]):
        if src["net"] and src["net"] == dst["net"] and src["instance"] != dst["instance"]:
            delay = max(0.0, dst["arrival"] - src["arrival"])
            scores[path["path_group"]][src["net"]] += delay * max(0, -path["slack"])
selected = {net for group in scores.values()
            for net in sorted(group, key=lambda n: (-group[n], n))[:4] if group[net] > 0}
for net in sorted(selected):
    print(net)
