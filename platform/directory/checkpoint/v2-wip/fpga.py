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
p.add_argument("--session", type=int, default=0)
p.add_argument("--linger", type=int, default=0)
p.add_argument("--ram", type=int, choices=(0, 1), default=0)
p.add_argument("--only", nargs="+", help="design names")
p.add_argument("--aw", type=int, default=5)
p.add_argument("--dw", type=int, default=8)
p.add_argument("--sets", type=int, default=4)
p.add_argument("--line-words", type=int, default=2)
p.add_argument("--hop", type=int, default=1)
p.add_argument("--mem-cycles", type=int, default=0)
p.add_argument("--synth-only", action="store_true")
a = p.parse_args()
DIR = [here / n for n in ("dir_l1.sv", "dir_bank.sv", "mesi_directory.sv")]
designs = []
for n in a.ports:
    bank = f"-set BANKS {min(4, n // 2)}"
    session = (f" -set SESSION {a.session} -set LINGER {a.linger}"
               f" -set RAM {a.ram}")
    suffix = (f"_ses{a.session}_lin{a.linger}_ram{a.ram}"
              if a.session or a.linger or a.ram else "")
    designs += [(f"snoop_serial_p{n}", n, "mesi_scalable", [here.parent / "rtl/mesi_scalable.sv"], ""),
                (f"snoop_parallel_p{n}", n, "mesi_snoop_parallel", [here / "mesi_snoop_parallel.sv"], ""),
                (f"directory{suffix}_p{n}", n, "mesi_directory", DIR, bank + session),
                (f"directory_ride{suffix}_p{n}", n, "mesi_directory", DIR,
                 bank + " -set RIDE 3" + session)]
if a.only:
    designs = [d for d in designs if d[0] in a.only]


def run(cmd, cwd, log):
    with (cwd / log).open("w") as f:
        subprocess.run(cmd, cwd=cwd, stdout=f, stderr=subprocess.STDOUT, check=True)
    return (cwd / log).read_text()


def build(d):
    name, ports, top, files, extra = d
    w = a.out.resolve() / name
    w.mkdir(parents=True, exist_ok=False)
    run(["yosys", "-p", f"read_verilog -sv {' '.join(map(str, files))}; chparam -set PORTS {ports} -set AW {a.aw} -set DW {a.dw} "
         f"-set SETS {a.sets} -set LINE_WORDS {a.line_words} -set HOP {a.hop} -set MEM_CYCLES {a.mem_cycles} "
         f"{extra} {top}; synth_ecp5 -flatten -top {top} -json n.json"],
        w, "synth.log")
    fmax = []
    if not a.synth_only:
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
                fmax_MHz=median(fmax) if fmax else None,
                fmax_min=min(fmax) if fmax else None,
                fmax_max=max(fmax) if fmax else None)


with cf.ThreadPoolExecutor(a.jobs) as pool:
    rows = list(pool.map(build, designs))
w = csv.DictWriter(sys.stdout, rows[0].keys(), lineterminator="\n")
w.writeheader()
w.writerows(rows)
