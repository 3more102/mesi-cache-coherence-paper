#!/usr/bin/env python3
"""Execute all formal matrix points and retain honest per-case outcomes."""
import argparse
import csv
import itertools
import os
import signal
from pathlib import Path
import shutil
import subprocess
import sys
import time

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--depth", type=int, default=8)
    p.add_argument("--mode", choices=("bmc", "prove"), default="bmc")
    p.add_argument("--timeout", type=int, default=600)
    a = p.parse_args()
    if a.depth < 2 or a.timeout < 1:
        p.error("invalid depth or timeout")
    for tool in ("sby", "yosys", "z3"):
        if not shutil.which(tool):
            p.error(f"missing dependency: {tool}")
    out = a.out.resolve()
    out.mkdir(parents=True, exist_ok=False)
    runner = Path(__file__).resolve().with_name("run_matrix.py")
    failed = False
    with (out / "ledger.csv").open("w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["ports", "protocol", "ways", "mode", "depth",
                         "status", "returncode", "elapsed_s", "log"])
        f.flush()
        for ports, proto, ways in itertools.product((2,4,8), (0,1,2), (1,2)):
            name = f"p{ports}_proto{proto}_w{ways}_{a.mode}_d{a.depth}"
            log = out / (name + ".log")
            cmd = [sys.executable, str(runner), "--ports", str(ports),
                   "--protocol", str(proto), "--ways", str(ways),
                   "--mode", a.mode, "--depth", str(a.depth), "--out", str(out)]
            start = time.monotonic()
            rc = ""
            with log.open("w") as stream:
                try:
                    with subprocess.Popen(cmd, stdout=stream, stderr=subprocess.STDOUT,
                                          start_new_session=True) as job:
                        try:
                            rc = job.wait(timeout=a.timeout)
                            status = "PASS" if rc == 0 else "NONPASS"
                        except subprocess.TimeoutExpired:
                            try:
                                os.killpg(job.pid, signal.SIGKILL)
                            except ProcessLookupError:
                                pass
                            rc = job.wait()
                            status = "TIMEOUT"
                        except BaseException:
                            try:
                                os.killpg(job.pid, signal.SIGKILL)
                            except ProcessLookupError:
                                pass
                            job.wait()
                            raise
                except OSError as exc:
                    print(f"Launch error: {exc}", file=stream)
                    status = "ERROR"
            writer.writerow([ports, proto, ways, a.mode, a.depth, status,
                             rc, round(time.monotonic()-start, 3), log.name])
            f.flush()
            print(name, status, flush=True)
            failed |= status != "PASS"
    return int(failed)

if __name__ == "__main__":
    sys.exit(main())
