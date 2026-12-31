#!/usr/bin/env python3
"""Paired V2 session/RAM measurements for false-sharing controls."""
import argparse
import concurrent.futures as cf
import csv
from pathlib import Path
import shutil
import subprocess
import tempfile
import threading

here = Path(__file__).resolve().parent
SOURCE_FIELDS = ("arch,ports,banks,words,sets,bus,hop,mem,grain,proto,hold,gap,ride,ordered,"
                 "workload,seed,think,ops,cycles,mean_latency,p50,p99,max_latency,jain,hits,"
                 "transactions,remote_lookups,useful,dirty,writebacks,busy_cycles,rides,bytes").split(",")
FIELDS = ["session", "linger", "ram", *SOURCE_FIELDS]
KEYS = FIELDS[:20]
SESSION_PAIRS = ((0, 0), (32, 4), (128, 24))


def key(row):
    return tuple(int(row[f]) for f in KEYS)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--jobs", type=int, default=1)
    p.add_argument("--ports", type=int, nargs="+", default=[2, 4, 8, 16, 32])
    p.add_argument("--workloads", type=int, nargs="+", default=[3, 13])
    p.add_argument("--seeds", type=int, default=5)
    p.add_argument("--ops", type=int, default=1000)
    p.add_argument("--think", type=int, default=4)
    a = p.parse_args()
    done = set()
    if a.out.exists():
        with a.out.open() as f:
            done = {key(r) for r in csv.DictReader(f)}
    else:
        a.out.parent.mkdir(parents=True, exist_ok=True)
        a.out.write_text(",".join(FIELDS) + "\n")

    builds = {}
    for ports in a.ports:
        for session, linger in SESSION_PAIRS:
            for ram in (0, 1):
                config = dict(ARCH=2, P=ports, BANKS=ports // 2, L=4, SETS=16,
                              BUS=4, HOP=2, M=8, GRAIN=1, HOLD=0, GAP=0,
                              RIDE=3, ORDERED=0, SESSION=session,
                              LINGER=linger, RAM=ram)
                ident = tuple(config.values())
                builds[ident] = (config, {(w, s, a.think)
                                          for w in a.workloads
                                          for s in range(1, a.seeds + 1)})
    lock = threading.Lock()

    def work(item):
        config, runs = item
        c = config
        prefix = (c["ARCH"], c["P"], c["BANKS"], c["L"], c["SETS"], c["BUS"],
                  c["HOP"], c["M"], c["GRAIN"], 1, c["HOLD"], c["GAP"],
                  c["RIDE"], c["ORDERED"])
        todo = sorted(r for r in runs
                      if (c["SESSION"], c["LINGER"], c["RAM"], *prefix, *r) not in done)
        if not todo:
            return
        with tempfile.TemporaryDirectory() as tmp:
            params = [f"-G{k}={v}" for k, v in config.items()]
            build = subprocess.run(
                ["verilator", "--binary", "--timing", "-O3", "--unroll-count", "8",
                 "--unroll-stmts", "200", "-CFLAGS", "-O1", "-Wno-fatal",
                 "-Wno-lint", "-Wno-style", "-Wno-MULTIDRIVEN", "--top-module",
                 "tb_arch", "-GCHECK=0", f"-GN={a.ops}", *params, "--Mdir", tmp,
                 "-j", "1", "dir_l1.sv", "dir_bank.sv", "mesi_directory.sv",
                 "mesi_snoop_parallel.sv", str(here.parents[2] / "rtl/mesi_scalable.sv"),
                 "tb_arch.sv"],
                cwd=here, capture_output=True, text=True)
            if build.returncode:
                raise RuntimeError(f"Verilator failed for {config}: {build.stderr[-1200:]}")
            rows = []
            for workload, seed, think in todo:
                result = subprocess.run([f"{tmp}/Vtb_arch", f"+wl={workload}",
                                         f"+seed={seed}", f"+think={think}"],
                                        capture_output=True, text=True)
                line = [x for x in result.stdout.splitlines() if x.startswith("ROW,")]
                if result.returncode or len(line) != 1:
                    raise RuntimeError(f"{config} {workload} {seed}: {result.stdout[-400:]}")
                rows.append(",".join(map(str, (c["SESSION"], c["LINGER"], c["RAM"])))
                            + "," + line[0][4:])
        with lock, a.out.open("a") as f:
            f.write("\n".join(rows) + "\n")
        print(f"{len(rows)} rows {params}", flush=True)

    if not shutil.which("verilator"):
        p.error("missing dependency: verilator")
    with cf.ThreadPoolExecutor(a.jobs) as pool:
        list(pool.map(work, builds.values()))
    with a.out.open() as f:
        rows = sorted(csv.DictReader(f), key=key)
    with a.out.open("w", newline="") as f:
        writer = csv.DictWriter(f, FIELDS, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    print(f"{len(rows)} rows, {len(builds)} builds")


if __name__ == "__main__":
    main()
