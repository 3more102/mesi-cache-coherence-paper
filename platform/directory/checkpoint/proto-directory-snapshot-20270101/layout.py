#!/usr/bin/env python3
"""Matched Nangate45 place and route with OpenROAD. See route.tcl.

Not signoff: one typical corner, no LVS or foundry DRC, vectorless power."""
import argparse
import concurrent.futures as cf
import csv
import os
from pathlib import Path
import re
import subprocess
import sys

here = Path(__file__).resolve().parent
p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--pdk", type=Path, required=True)
p.add_argument("--openroad", default="openroad")
p.add_argument("--out", type=Path, required=True)
p.add_argument("--jobs", type=int, default=2)
p.add_argument("--threads", type=int, default=2)
p.add_argument("--ports", type=int, nargs="+", default=[2, 4, 8])
p.add_argument("--period", type=float, default=1.2)
p.add_argument("--util", type=int, default=55)
p.add_argument("--core-only", action="store_true", help="drop the event outputs that exist only for measurement")
p.add_argument("--only", nargs="+", help="design names")
a = p.parse_args()
pdk = a.pdk.resolve()
for line in (here / "pdk.sha256").read_text().splitlines():
    digest, name = line.split()
    got = subprocess.run(["sha256sum", pdk / name], capture_output=True, text=True, check=True).stdout.split()[0]
    if got != digest:
        p.error(f"unexpected {name}")
DIR = [here / n for n in ("dir_l1.sv", "dir_bank.sv", "mesi_directory.sv")]
designs = []
for n in a.ports:
    bank = f"-set BANKS {min(4, n // 2)}"
    designs += [(f"snoop_parallel_p{n}", n, "mesi_snoop_parallel", [here / "mesi_snoop_parallel.sv"], ""),
                (f"directory_p{n}", n, "mesi_directory", DIR, bank),
                (f"directory_ride_p{n}", n, "mesi_directory", DIR, bank + " -set RIDE 3"),
                (f"directory_session_p{n}", n, "mesi_directory", DIR, bank + " -set RIDE 3 -set SESSION 128 -set LINGER 24")]
if a.only:
    designs = [d for d in designs if d[0] in a.only]
# Events are observation logic. Removing them from every design leaves the protocol.
STRIP = "hierarchy -top {top}; rename -top {top}; proc; flatten; delete -output o:ev_* o:bank_busy; opt_clean -purge; " if a.core_only else ""


def build(d):
    name, ports, top, files, extra = d
    w = a.out.resolve() / name
    w.mkdir(parents=True, exist_ok=False)
    lib = pdk / "typ.lib"
    script = (f"read_verilog -sv {' '.join(map(str, files))}; chparam -set PORTS {ports} -set AW 5 -set DW 8 "
              f"-set SETS 4 -set LINE_WORDS 2 -set MEM_CYCLES 0 {extra} {top}; {STRIP.format(top=top)}synth -flatten -top {top} -noabc; "
              f"dfflibmap -liberty {lib}; abc -liberty {lib}; hilomap -hicell LOGIC1_X1 Z -locell LOGIC0_X1 Z; "
              f"rename -top {top}; opt_clean -purge; write_verilog -noattr -noexpr -nohex -nodec net.v")
    with (w / "synth.log").open("w") as f:
        subprocess.run(["yosys", "-p", script], cwd=w, stdout=f, stderr=subprocess.STDOUT, check=True)
    env = {**os.environ, "PDK": str(pdk), "NET": "net.v", "TOP": top, "PERIOD": str(a.period),
           "UTIL": str(a.util), "OUT": "."}
    with (w / "route.log").open("w") as f:
        subprocess.run([a.openroad, "-no_splash", "-exit", "-threads", str(a.threads), here / "route.tcl"],
                       cwd=w, env=env, stdout=f, stderr=subprocess.STDOUT, check=True)
    log = (w / "route.log").read_text()
    if "RESULT vias_wires done" not in log or re.search(r"^\[ERROR", log, re.M):
        raise RuntimeError(f"{name}: incomplete")
    setup, hold = (float(re.findall(rf"worst slack {k} ([-\d.]+)", log)[-1]) for k in ("max", "min"))
    area, util = re.findall(r"Design area ([\d.]+) um\^2 (\d+)% utilization", log)[-1]
    power = re.findall(r"^Total +(\S+) +(\S+) +(\S+) +(\S+)", log, re.M)[-1]
    drc = (w / "drc.rpt").read_text()
    wire = sum(float(x) for x in re.findall(r"Total wire length = (\d+) um", log)[-1:])
    print(name, "done", file=sys.stderr, flush=True)
    return dict(design=name, ports=ports, target_ns=a.period, setup_slack_ns=setup, hold_slack_ns=hold,
                achieved_ns=round(a.period - setup, 4), fmax_MHz=round(1000 / (a.period - setup), 1),
                area_um2=area, utilization=util, wire_um=int(wire), router_violations=drc.count("violation type"),
                dynamic_mW=round(1e3 * (float(power[0]) + float(power[1])), 4),
                leakage_mW=round(1e3 * float(power[2]), 4))


with cf.ThreadPoolExecutor(a.jobs) as pool:
    rows = list(pool.map(build, designs))
w = csv.DictWriter(sys.stdout, rows[0].keys(), lineterminator="\n")
w.writeheader()
w.writerows(rows)
