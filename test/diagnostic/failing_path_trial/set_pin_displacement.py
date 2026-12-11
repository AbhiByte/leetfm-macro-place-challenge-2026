"""Apply the recorded path-guided SRAM move to the captured manufacturing-grid fixture."""
from decimal import Decimal
from hashlib import sha256
from pathlib import Path
import sys

path = Path(sys.argv[1])
if sha256(path.read_bytes()).hexdigest() != "938b03029e9998aec6eda1a754f7b589b270a2a556def94352561d40d20eb23f":
    raise ValueError("Unexpected baseline physical inputs")
dx = Decimal(sys.argv[2]) * 2000
if dx % 10:
    raise ValueError("Displacement exceeds the manufacturing-grid precision")
target = "u_NV_NVDLA_cbuf/u_cbuf_ram_bank11_ram0/rmod/rmod_a"
rows = [line.split("\t") for line in path.read_text().splitlines()]
[row] = [r for r in rows if r[0] == target]
row[2] = str(int(row[2]) + int(dx))
path.write_text("".join("\t".join(r) + "\n" for r in rows))
print(f"SRAM {target} dx={sys.argv[2]} µm, sha256 {sha256(path.read_bytes()).hexdigest()}")
