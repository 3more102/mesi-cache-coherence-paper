#!/usr/bin/env python3
"""BMC all progress mutations under a short session-enabled configuration."""
from pathlib import Path
import subprocess
import sys
import tempfile

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here.parent))
from mutations import PROGRESS_MUTATIONS  # noqa: E402

common = [
    "--mode", "bmc", "--depth", "40", "--progress", "--PORTS", "4",
    "--BANKS", "2", "--LINE_WORDS", "1", "--SETS", "1", "--AW", "2",
    "--DW", "1", "--SESSION", "4", "--LINGER", "2", "--timeout", "120",
]
failures = []
with tempfile.TemporaryDirectory() as td:
    for name in PROGRESS_MUTATIONS:
        out = Path(td) / name
        args = ["python3", str(here / "run.py"), "--out", str(out),
                "--mutant", name, *common]
        if name == "unbounded-hold":
            args += ["--HOLD", "4", "--GAP", "2"]
        run = subprocess.run(args, capture_output=True, text=True, timeout=150)
        result = (run.stdout + run.stderr).strip()
        print(result, flush=True)
        if run.returncode != 0 or not result.startswith("OK "):
            failures.append(name)
if failures:
    raise SystemExit("undetected progress mutations: " + ", ".join(failures))
print(f"DETECTED {len(PROGRESS_MUTATIONS)}/{len(PROGRESS_MUTATIONS)} progress mutations")
