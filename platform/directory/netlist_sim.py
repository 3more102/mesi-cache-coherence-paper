#!/usr/bin/env python3
"""Run routed netlists from layout.py in the self-checking harness.

The netlist must finish every run with the same cycle count, latencies and
event counts as the RTL. Zero-delay functional cells, so this checks logic,
not timing."""
import argparse
from pathlib import Path
import re
import subprocess
import sys

here = Path(__file__).resolve().parent
p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--layout", type=Path, required=True, help="output directory of layout.py")
p.add_argument("--lib", type=Path, required=True)
p.add_argument("--out", type=Path, required=True)
p.add_argument("--ops", type=int, default=150)
a = p.parse_args()
a.out.mkdir(parents=True)
out = a.out.resolve()
subprocess.run(["yosys", "-q", "-p", f"read_liberty -ignore_miss_func {a.lib.resolve()}; proc; write_verilog -noattr {out}/cells.v"],
               check=True, capture_output=True)
RTL = {"mesi_directory": ["dir_l1.sv", "dir_bank.sv", "mesi_directory.sv"], "mesi_snoop_parallel": ["mesi_snoop_parallel.sv"]}
bench = (here / "tb_arch.sv").read_text()
# Internal names do not survive synthesis. They only feed traffic counters.
bench, n = re.subn(r"dut\.(otype\[2\*gp\]|held)", "1'b0", bench)
assert n == 2
(out / "tb.sv").write_text(bench)
others = {"mesi_directory": "mesi_snoop_parallel", "mesi_snoop_parallel": "mesi_directory"}
bad = 0
for d in sorted(x for x in a.layout.iterdir() if (x / "final.v").exists()):
    top = "mesi_directory" if d.name.startswith("directory") else "mesi_snoop_parallel"
    ports = int(d.name.rsplit("_p", 1)[1])
    net = (d / "final.v").read_text()
    net, n = re.subn(rf"^module {top} ", f"module {top}_net ", net, flags=re.M)
    assert n == 1
    head = next(here.glob(f"{top}.sv")).read_text()
    header = head[head.index(f"module {top}"):head.index(");", head.index(")(")) + 2]
    names = re.findall(r"^ (?:in|out)put (?:\[[^]]+\] )?(\w+);", net, re.M)
    wrap = header + f"\n{top}_net net(" + ",".join(f".{x}({x})" for x in names) + ");\nendmodule\n"
    (out / f"{d.name}.sv").write_text("`timescale 1ns/1ps\n" + wrap + net)
    params = dict(ARCH=2 if top == "mesi_directory" else 1, P=ports, A=5, D=8, SETS=4, L=2, N=a.ops, CHECK=0,
                  BANKS=min(4, ports // 2) if top == "mesi_directory" else 1, RIDE=3 if "ride" in d.name else 0)
    flags = [f"-Ptb_arch.{k}={v}" for k, v in params.items()]
    serial = here.parent / "rtl/mesi_scalable.sv"
    rtl = [here / f for f in RTL[top]]
    rest = [here / f for f in RTL[others[top]]] + [serial]
    result = []
    for tag, files in (("rtl", rtl), ("net", [out / f"{d.name}.sv", out / "cells.v"])):
        exe = out / f"{d.name}.{tag}"
        subprocess.run(["iverilog", "-g2012", "-s", "tb_arch", *flags, "-o", exe, out / "tb.sv", *files, *rest], check=True)
        rows = []
        for wl in (9, 3, 7):
            for seed in (1, 2):
                r = subprocess.run(["vvp", "-n", exe, f"+wl={wl}", f"+seed={seed}"], capture_output=True, text=True)
                rows.append([x for x in r.stdout.splitlines() if x.startswith("ROW,")] if r.returncode == 0 else r.stdout[-200:])
        result.append(rows)
    same = result[0] == result[1] and all(isinstance(r, list) and len(r) == 1 for r in result[0])
    bad += not same
    print(f"{'PASS' if same else 'FAIL'} {d.name}: {len(result[0])} runs, {ports * a.ops} operations each", flush=True)
    if not same:
        print(result[0][0], result[1][0], file=sys.stderr)
sys.exit(bool(bad))
