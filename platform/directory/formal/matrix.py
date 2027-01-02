#!/usr/bin/env python3
"""Run the archived proof, cover and fault jobs. Failures never stop the rest."""
import argparse
import concurrent.futures as cf
from pathlib import Path
import subprocess
import sys
import time

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here.parent))
from mutations import MUTATIONS, PROGRESS_MUTATIONS  # noqa: E402

p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--out", type=Path, required=True)
p.add_argument("--jobs", type=int, default=2)
p.add_argument("--timeout", type=int, default=1500)
p.add_argument("--quick", action="store_true", help="two-core proofs and faults only")
a = p.parse_args()

SMALL = "--SETS 1 --AW 2 --DW 1"
TINY = "--SETS 1 --LINE_WORDS 1 --AW 1 --DW 1"   # two one-bit lines that conflict
PROVE = ["", "--RIDE 0", "--RIDE 1", "--RIDE 2", "--PROTOCOL 0", "--BANKS 2 --HOP 2 --MEM_CYCLES 2",
         "--SETS 1 --LINE_WORDS 1 --AW 2 --DW 4", "--HOLD 3", "--ORDERED 1", "--HOLD 3 --GAP 2 --BANKS 2",
         "--solver z3", "--solver z3 --RIDE 0", "--solver z3 --PROTOCOL 0"]
# SETS below BANKS puts a victim and the line replacing it in different banks.
CROSS = "--SETS 1 --BANKS 2 --AW 3 --DW 1"
PROVE += [CROSS, f"{CROSS} --RIDE 0", f"{CROSS} --ORDERED 1", f"{CROSS} --HOLD 3 --GAP 2"]
PROVE_MORE = [f"--PORTS 4 {CROSS}", f"--PORTS 8 {CROSS}",
    "--PORTS 4", "--PORTS 4 --RIDE 0", "--PORTS 4 --GRAIN 2", "--PORTS 4 --BANKS 2",
    "--PORTS 4 --BANKS 2 --PROTOCOL 0", "--PORTS 4 --BANKS 2 --HOLD 3 --GAP 2",
    "--PORTS 4 --BANKS 2 --ORDERED 1", "--PORTS 4 --BANKS 2 --solver z3",
    "--PORTS 8", "--PORTS 8 --BANKS 2 --ORDERED 1", "--PORTS 8 --BANKS 2", "--PORTS 8 --BANKS 2 --GRAIN 4", "--PORTS 8 --BANKS 4 --SETS 4 --AW 4",
    "--PORTS 8 --BANKS 2 --HOLD 3 --GAP 2",
    f"--PORTS 16 {TINY}", "--PORTS 16 --BANKS 2", f"--PORTS 16 --RIDE 0 {TINY}",
    f"--PORTS 32 {TINY}", f"--PORTS 32 --RIDE 0 {TINY}", f"--PORTS 32 --GRAIN 4 {TINY}"]
# End-to-end response bound. It excludes deadlock and starvation.
BOUND = [SMALL, f"{SMALL} --RIDE 0", f"{SMALL} --HOLD 3", f"{SMALL} --HOLD 3 --GAP 2",
         f"{SMALL} --HOP 2 --MEM_CYCLES 2 --ORDERED 1", f"{SMALL} --HOP 2 --MEM_CYCLES 2 --RIDE 0",
         f"{SMALL} --PROTOCOL 0", CROSS, f"{CROSS} --HOP 2 --HOLD 3"]
BOUND_MORE = [f"--PORTS 4 {SMALL}", f"--PORTS 4 {CROSS} --HOLD 3 --GAP 2", f"--PORTS 8 {CROSS}", f"--PORTS 16 {TINY}"]
# The same checks must still reject faults at the largest sizes.
LARGE_FAULTS = [("skip-first-sharer-probe", 16, 12), ("rider-store-lost", 16, 12),
                ("skip-first-sharer-probe", 32, 12), ("rider-store-lost", 32, 12)]
jobs = [(f"prove{i:02d}", f"--mode prove --depth 2 {x}")
        for i, x in enumerate(PROVE + ([] if a.quick else PROVE_MORE))]
jobs += [(f"bound{i:02d}", f"--progress --mode prove --depth 2 {x}")
         for i, x in enumerate(BOUND + ([] if a.quick else BOUND_MORE))]
jobs.append(("cover", f"--mode cover --depth 20 {SMALL}"))
jobs.append(("cover-riders", f"--mode cover --depth 20 --PORTS 4 {SMALL}"))
jobs.append(("cover-banks", f"--mode cover --depth 20 --BANKS 2 --SETS 2 --LINE_WORDS 1 --AW 2 --DW 1"))
# With two cores a store waits for one reply, so this fault needs four.
jobs += [(m, f"--mode bmc --depth 18 --mutant {m} {SMALL}"
          + (" --PORTS 4" if m == "close-on-first-reply" else "")) for m in MUTATIONS]
jobs += [(m, f"--mode bmc --depth 18 --mutant {m} --HOLD 3 {SMALL}"
          + (" --PORTS 4" if m == "open-rider-set" else "")) for m in PROGRESS_MUTATIONS]
if not a.quick:
    jobs += [(f"{m}-p{n}", f"--mode bmc --depth {d} --mutant {m} --PORTS {n} {TINY}") for m, n, d in LARGE_FAULTS]
a.out.mkdir(parents=True, exist_ok=False)


def run(job):
    name, args = job
    start = time.monotonic()
    r = subprocess.run([sys.executable, here / "run.py", "--out", a.out / name,
                        "--timeout", str(a.timeout), *args.split()], capture_output=True, text=True)
    line = (r.stdout.strip().splitlines() or [r.stderr.strip()[-200:]])[-1]
    print(f"{name}: {line} [{time.monotonic() - start:.0f}s]", file=sys.stderr, flush=True)
    return r.returncode, f"{name}: {line}"


with cf.ThreadPoolExecutor(a.jobs) as pool:
    results = list(pool.map(run, jobs))
for _, line in results:
    print(line)
bad = sum(code != 0 for code, _ in results)
print(f"{'PASS' if not bad else 'FAIL'} {len(results) - bad}/{len(results)} formal jobs")
sys.exit(bool(bad))
