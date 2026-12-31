#!/usr/bin/env python3
"""ECP5 LFE5U-85F place and route, out of context, median of several seeds.

Out of context means no I/O buffers, because 16 cores need more pins than any
package has. Frequency covers register-to-register paths only."""
import argparse
import concurrent.futures as cf
import csv
from pathlib import Path
import re
from statistics import median
import subprocess
import sys

here = Path(__file__).resolve().parent
p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--out", type=Path, required=True)
p.add_argument("--jobs", type=int, default=2)
p.add_argument("--ports", type=int, nargs="+", default=[2, 4, 8, 16])
p.add_argument("--seeds", type=int, default=3)
a = p.parse_args()
DIR = [here / n for n in ("dir_l1.sv", "dir_bank.sv", "mesi_directory.sv")]
designs = []
for n in a.ports:
    bank = f"-set BANKS {min(4, n // 2)}"
    designs += [(f"snoop_serial_p{n}", n, "mesi_scalable", [here.parent / "rtl/mesi_scalable.sv"], ""),
                (f"snoop_parallel_p{n}", n, "mesi_snoop_parallel", [here / "mesi_snoop_parallel.sv"], ""),
                (f"directory_p{n}", n, "mesi_directory", DIR, bank),
                (f"directory_ride_p{n}", n, "mesi_directory", DIR, bank + " -set RIDE 3")]


def run(cmd, cwd, log):
    with (cwd / log).open("w") as f:
        subprocess.run(cmd, cwd=cwd, stdout=f, stderr=subprocess.STDOUT, check=True)
    return (cwd / log).read_text()


def build(d):
    name, ports, top, files, extra = d
    w = a.out.resolve() / name
    w.mkdir(parents=True, exist_ok=False)
    run(["yosys", "-p", f"read_verilog -sv {' '.join(map(str, files))}; chparam -set PORTS {ports} -set AW 5 -set DW 8 "
         f"-set SETS 4 -set LINE_WORDS 2 -set MEM_CYCLES 0 {extra} {top}; synth_ecp5 -flatten -top {top} -json n.json"],
        w, "synth.log")
    fmax = []
    for seed in range(1, a.seeds + 1):
        log = run(["nextpnr-ecp5", "--85k", "--out-of-context", "--json", "n.json", "--freq", "100", "--seed", str(seed),
                   "--timing-allow-fail"], w, f"route{seed}.log")
        if "Program finished normally" not in log:
            raise RuntimeError(f"{name}: routing failed")
        fmax.append(float(re.findall(r"Max frequency for clock .*: ([\d.]+) MHz", log)[-1]))
    use = {k: int(re.findall(rf"{k}: +(\d+)/", log)[-1]) for k in ("Total LUT4s", "Total DFFs", "DP16KD", "MULT18X18D")}
    print(name, "done", file=sys.stderr, flush=True)
    return dict(design=name, ports=ports, lut4=use["Total LUT4s"], ff=use["Total DFFs"], bram=use["DP16KD"],
                dsp=use["MULT18X18D"], lut_use_pct=round(100 * use["Total LUT4s"] / 83640, 1),
                fmax_MHz=median(fmax), fmax_min=min(fmax), fmax_max=max(fmax))


with cf.ThreadPoolExecutor(a.jobs) as pool:
    rows = list(pool.map(build, designs))
w = csv.DictWriter(sys.stdout, rows[0].keys(), lineterminator="\n")
w.writeheader()
w.writerows(rows)
