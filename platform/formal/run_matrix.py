#!/usr/bin/env python3
"""Run one explicit formal matrix point; no archived evidence is overwritten."""
import argparse
from pathlib import Path
import subprocess

here = Path(__file__).resolve().parent
p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--ports", type=int, choices=(2,4,8), required=True)
p.add_argument("--protocol", type=int, choices=(0,1,2), required=True)
p.add_argument("--ways", type=int, choices=(1,2), default=1)
p.add_argument("--mode", choices=("bmc","prove"), default="bmc")
p.add_argument("--depth", type=int, default=8)
p.add_argument("--out", type=Path, required=True)
args = p.parse_args()
if args.depth < 2:
    p.error("depth must be at least two")
out = args.out.resolve() / f"p{args.ports}_proto{args.protocol}_w{args.ways}_{args.mode}_d{args.depth}"
out.mkdir(parents=True, exist_ok=False)
rtl = (here.parent / "rtl/mesi_scalable.sv").read_text()
assert rtl.count("endmodule") == 1
(out / "matrix.sv").write_text(rtl.replace("endmodule", (here / "matrix.svh").read_text()+"\nendmodule\n"))
(out / "matrix.sby").write_text(f"""[options]
mode {args.mode}
depth {args.depth}

[engines]
smtbmc --unroll z3

[script]
read -formal -sv matrix.sv
chparam -set PORTS {args.ports} -set PROTOCOL {args.protocol} -set WAYS {args.ways} -set AW 3 -set DW 4 -set SETS 2 -set MEM_CYCLES 1 mesi_scalable
prep -top mesi_scalable -flatten
delete -output o:*
opt_clean
memory_map
opt -full

[files]
matrix.sv
""")
subprocess.run(["sby", "matrix.sby"], cwd=out, check=True)
if not (out / "matrix/PASS").is_file():
    raise RuntimeError("Missing PASS marker")
print(f"PASS {out.name}; scope: {args.mode}, reset-once, 8 words, 4-bit data")
