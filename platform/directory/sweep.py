#!/usr/bin/env python3
"""Measured sweep. Resumable: finished rows in the output CSV are kept.

Base point: bus 4 cycles, hop 2 cycles, so an uncontended clean miss differs by
one cycle between bus and directory. Memory 8 cycles, 16 sets of 4 words."""
import argparse
import concurrent.futures as cf
import csv
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import threading

here = Path(__file__).resolve().parent
SOURCES = ["dir_l1.sv", "dir_bank.sv", "mesi_directory.sv", "mesi_snoop_parallel.sv",
           "../rtl/mesi_scalable.sv", "tb_arch.sv"]
FIELDS = ("arch,ports,banks,words,sets,bus,hop,mem,grain,proto,hold,gap,workload,seed,think,"
          "ops,cycles,mean_latency,p50,p99,max_latency,jain,hits,transactions,remote_lookups,"
          "useful,dirty,writebacks,busy_cycles").split(",")
BASE = dict(ARCH=2, P=16, BANKS=8, L=4, SETS=16, BUS=4, HOP=2, M=8, GRAIN=1, HOLD=0, GAP=0)
ALL = (0, 2, 3, 4, 5, 6, 7, 8)


def points():
    """Yield (configuration, workloads, think times)."""
    for p in (2, 4, 8, 16, 32):
        for extra in (dict(ARCH=0, BANKS=1), dict(ARCH=1, BANKS=1), dict(BANKS=1),
                      dict(BANKS=p // 2), dict(BANKS=p // 2, HOLD=32, GAP=2)):
            yield dict(P=p, **extra), ALL, (0, 4)
    for hop in (1, 4, 8):
        yield dict(HOP=hop), ALL, (0,)
    for banks in (2, 4, 16):
        yield dict(BANKS=banks), ALL, (0,)
    for grain in (2, 4, 8, 32):
        yield dict(P=32, BANKS=16, GRAIN=grain), ALL, (0,)
    for hold, gap in ((0, 0), (32, 2), (32, 0), (32, 1), (32, 4), (8, 2), (128, 2)):
        yield dict(HOLD=hold, GAP=gap), (2, 3, 4, 6, 7), (0, 1, 2, 4, 8, 16)
    for sets in (8, 32):
        yield dict(SETS=sets), (5, 6, 8), (0,)
        yield dict(SETS=sets, ARCH=1, BANKS=1), (5, 6, 8), (0,)
    for mem in (0, 32):
        yield dict(M=mem), ALL, (0,)
        yield dict(M=mem, ARCH=1, BANKS=1), ALL, (0,)


def key(row):
    return tuple(int(row[f]) for f in FIELDS[:15])


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", type=Path, default=here / "results/sweep.csv")
    p.add_argument("--jobs", type=int, default=os.cpu_count())
    p.add_argument("--seeds", type=int, default=5)
    p.add_argument("--ops", type=int, default=2000, help="operations per core")
    a = p.parse_args()
    done = set()
    if a.out.exists():
        with a.out.open() as f:
            done = {key(r) for r in csv.DictReader(f)}
    else:
        a.out.write_text(",".join(FIELDS) + "\n")
    builds = {}
    for change, workloads, thinks in points():
        config = {**BASE, **change}
        ident = tuple(config.values())
        runs = builds.setdefault(ident, (config, set()))[1]
        runs.update((w, s, t) for w in workloads for t in thinks for s in range(1, a.seeds + 1))
    lock = threading.Lock()

    def work(item):
        config, runs = item
        c = config
        prefix = (c["ARCH"], c["P"], c["BANKS"], c["L"], c["SETS"], c["BUS"], c["HOP"], c["M"],
                  c["GRAIN"], 1, c["HOLD"], c["GAP"])
        todo = sorted(r for r in runs if (*prefix, *r) not in done)
        if not todo:
            return
        with tempfile.TemporaryDirectory() as tmp:
            params = [f"-G{k}={v}" for k, v in config.items()]
            subprocess.run(["verilator", "--binary", "--timing", "-O3", "--unroll-count", "8",
                            "--unroll-stmts", "200", "-CFLAGS", "-O0", "-Wno-fatal", "-Wno-lint",
                            "-Wno-style", "-Wno-MULTIDRIVEN", "--top-module", "tb_arch",
                            "-GCHECK=0", f"-GN={a.ops}", *params, "--Mdir", tmp, "-j", "1",
                            *SOURCES], cwd=here, check=True, capture_output=True)
            rows = []
            for w, s, t in todo:
                r = subprocess.run([f"{tmp}/Vtb_arch", f"+wl={w}", f"+seed={s}", f"+think={t}"],
                                   capture_output=True, text=True)
                line = [x for x in r.stdout.splitlines() if x.startswith("ROW,")]
                if r.returncode or len(line) != 1:
                    raise RuntimeError(f"{config} {w} {s} {t}: {r.stdout[-400:]}")
                rows.append(line[0][4:])
        with lock, a.out.open("a") as f:
            f.write("\n".join(rows) + "\n")
        print(f"{len(rows)} rows {params}", flush=True)

    if not shutil.which("verilator"):
        p.error("missing dependency: verilator")
    with cf.ThreadPoolExecutor(a.jobs) as pool:
        list(pool.map(work, builds.values()))
    # Canonical order makes reruns comparable byte for byte.
    with a.out.open() as f:
        rows = sorted(csv.DictReader(f), key=key)
    with a.out.open("w", newline="") as f:
        w = csv.DictWriter(f, FIELDS, lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    print(f"{len(rows)} rows, {len(builds)} builds")


if __name__ == "__main__":
    main()
