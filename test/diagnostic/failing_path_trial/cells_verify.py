from pathlib import Path
import sys

work = Path(sys.argv[1])
def records(path):
    return {r[0]: r[1:] for line in path.read_text().splitlines() if not line.startswith("#")
            for r in [line.split("\t")]}

before = records(work / "instances.tsv")
control = records(work / "control-positions.tsv")
after = records(work / "moved-positions.tsv")
assert before == control, "Control legalization altered the checkpoint"
assert before.keys() == after.keys()
expected = records(work / "moves.tsv")
for name, base in before.items():
    new = after[name]
    if name not in expected:
        assert new == base, name
        continue
    master, x, y, target, sites = expected[name]
    assert base[:4] == [master, "PLACED", x, y]
    assert new == [master, "PLACED", target, y, str(int(base[4]) + int(target) - int(x)), base[5]]
print("Verified unchanged control and all", len(expected), "cell moves post-legalization")
