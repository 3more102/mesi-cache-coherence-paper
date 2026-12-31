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
PROVE = ["", "--PROTOCOL 0", "--BANKS 2 --HOP 2 --MEM_CYCLES 2", "--SETS 1 --LINE_WORDS 1 --AW 2 --DW 4",
         "--HOLD 3", "--HOLD 3 --GAP 2 --BANKS 2",
         "--PORTS 4", "--PORTS 4 --GRAIN 2", "--PORTS 4 --BANKS 2", "--PORTS 4 --BANKS 2 --PROTOCOL 0",
         "--PORTS 8 --BANKS 2 --GRAIN 4", "--PORTS 8 --BANKS 2"]
if a.quick:
    PROVE = PROVE[:6]
jobs = [(f"prove{i}", f"--mode prove --depth 2 {x}") for i, x in enumerate(PROVE)]
jobs.append(("cover", f"--mode cover --depth 24 {SMALL}"))
jobs += [(m, f"--mode bmc --depth 18 --mutant {m} {SMALL}") for m in MUTATIONS]
jobs += [(m, f"--mode bmc --depth 18 --mutant {m} --HOLD 3 {SMALL}") for m in PROGRESS_MUTATIONS]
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
