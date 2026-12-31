#!/usr/bin/env python3
"""Check and measure the Locality-Aware baseline. Rows match results/sweep.csv plus a pct column."""
import argparse
import concurrent.futures as cf
import csv
import importlib.util
from pathlib import Path
import subprocess
import sys
import tempfile

here = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("sweep", here.parent / "sweep.py")
sys.dont_write_bytecode = True
sweep = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sweep)
p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--check", action="store_true", help="self-checking runs only")
p.add_argument("--out", type=Path, default=here.parent / "results/locality.csv")
p.add_argument("--jobs", type=int, default=4)
a = p.parse_args()
RTL = [here / n for n in ("dir_l1.sv", "dir_bank.sv", "mesi_directory.sv")]
RTL += [here.parent / "mesi_snoop_parallel.sv", here.parent.parent / "rtl/mesi_scalable.sv", here.parent / "tb_arch.sv"]


def check(job):
    pct, config = job
    with tempfile.TemporaryDirectory() as tmp:
        flags = [f"-Ptb_arch.{k}={v}" for k, v in config.items()]
        subprocess.run(["iverilog", "-g2012", f"-DLA_PCT={pct}", "-s", "tb_arch", *flags, "-o", f"{tmp}/s", *RTL], check=True)
        r = subprocess.run(["vvp", "-n", f"{tmp}/s"], capture_output=True, text=True)
    line = [x for x in r.stdout.splitlines() if x.startswith("PASS")]
    return f"pct={pct} {line[0]}" if line and r.returncode == 0 else f"FAIL pct={pct} {config} {r.stdout[-300:]}"


def measure(job):
    pct, c, runs = job
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(["verilator", "--binary", "--timing", "-O3", "--unroll-count", "8", "--unroll-stmts", "200",
                        "-CFLAGS", "-O1", "-Wno-fatal", "-Wno-lint", "-Wno-style", "-Wno-MULTIDRIVEN", "--top-module",
                        "tb_arch", f"-DLA_PCT={pct}", "-GCHECK=0", "-GN=1000", *[f"-G{k}={v}" for k, v in c.items()],
                        "--Mdir", tmp, "-j", "1", *RTL], check=True, capture_output=True)
        rows = []
        for w, s, t in runs:
            r = subprocess.run([f"{tmp}/Vtb_arch", f"+wl={w}", f"+seed={s}", f"+think={t}"], capture_output=True, text=True)
            line = [x for x in r.stdout.splitlines() if x.startswith("ROW,")]
            if r.returncode or len(line) != 1:
                raise RuntimeError(f"{pct} {c} {w} {s} {t}: {r.stdout[-300:]}")
            rows.append([pct, *line[0][4:].split(",")])
    print(len(rows), "rows", pct, c["P"], file=sys.stderr, flush=True)
    return rows


with cf.ThreadPoolExecutor(a.jobs) as pool:
    if a.check:
        jobs = [(pct, dict(ARCH=2, P=n, BANKS=b, SETS=2, L=l, A=5, HOP=h, M=m, WL=9, N=ops, SEED=s, GAPS=g))
                for pct in (1, 2, 4, 8) for n, b, l, h, m, ops in ((2, 1, 2, 1, 0, 500), (4, 2, 2, 1, 0, 400), (8, 2, 4, 2, 2, 200))
                for s in (1, 2) for g in (0, 3)]
        lines = list(pool.map(check, jobs))
        print("\n".join(lines))
        bad = sum(x.startswith("FAIL") for x in lines)
        print(f"{'FAIL' if bad else 'PASS'} {len(lines) - bad}/{len(lines)} locality baseline runs")
        sys.exit(bool(bad))
    jobs = []
    for n in (2, 4, 8, 16, 32):
        for pct in ((2, 4, 8) if n == 16 else (4,)):
            runs = [(w, s, t) for w in sweep.ALL for s in range(1, 6) for t in (0, 4)]
            if n == 16:
                runs += [(w, s, t) for w in sweep.HOT for s in range(1, 6) for t in (1, 2, 8, 16, 64)]
            jobs.append((pct, {**sweep.BASE, "P": n, "BANKS": n // 2}, runs))
    rows = sorted((r for part in pool.map(measure, jobs) for r in part), key=lambda r: [float(x) for x in r[:18]])
with a.out.open("w", newline="") as f:
    w = csv.writer(f, lineterminator="\n")
    w.writerow(["pct", *sweep.FIELDS])
    w.writerows(rows)
