"""Apply the recorded path-guided SRAM move to the captured manufacturing-grid fixture."""
from decimal import Decimal
from hashlib import sha256
from pathlib import Path
import sys

path = Path(sys.argv[1])
if sha256(path.read_bytes()).hexdigest() != "938b03029e9998aec6eda1a754f7b589b270a2a556def94352561d40d20eb23f":
    raise ValueError("Unexpected baseline physical inputs")
# Named holdout controls and guide-ranked moves from the upstream replay.
extras = {
    "matched": ("24_ram0", ("a",), 12, 0),
    "guide1": ("5_ram1", ("a", "b"), 0, -6),
    "guide2": ("9_ram0", ("a", "b"), -0.75, -0.75),
}
arg = sys.argv[2]
bank, ports, dx, dy = extras[arg] if arg in extras else ("11_ram0", ("a",), Decimal(arg), 0)
x, y = (Decimal(str(v)) * 2000 for v in (dx, dy))
if x % 10 or y % 10:
    raise ValueError("Displacement exceeds the manufacturing-grid precision")
rows = [line.split("\t") for line in path.read_text().splitlines()]
for port in ports:
    name = f"u_NV_NVDLA_cbuf/u_cbuf_ram_bank{bank}/rmod/rmod_{port}"
    [row] = [r for r in rows if r[0] == name]
    row[2] = str(int(row[2]) + int(x))
    row[3] = str(int(row[3]) + int(y))
path.write_text("".join("\t".join(r) + "\n" for r in rows))
print(f"Placement {arg}, sha256 {sha256(path.read_bytes()).hexdigest()}")
