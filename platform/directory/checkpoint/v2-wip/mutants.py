#!/usr/bin/env python3
"""Every single-edit fault must be rejected by the simulation harness."""
from pathlib import Path
import subprocess
import tempfile
from mutations import MUTATIONS

here = Path(__file__).resolve().parent
SOURCES = ["dir_l1.sv", "dir_bank.sv", "mesi_directory.sv", "mesi_snoop_parallel.sv",
           str(here.parents[2] / "rtl" / "mesi_scalable.sv"), "tb_arch.sv"]
CONFIGS = [dict(P=4, BANKS=2, SETS=2, L=2, A=5, WL=9, N=600, GAPS=g, SEED=s, RIDE=3, **x)
           for x in (dict(), dict(SESSION=20, LINGER=4, RAM=1), dict(SESSION=20, LINGER=4, ORDERED=1))
           for g, s in ((0, 1), (1, 2), (0, 3))]


def simulate(directory, config):
    args = [f"-Ptb_arch.{k}={v}" for k, v in config.items()]
    exe = directory / "sim"
    subprocess.run(["iverilog", "-g2012", "-s", "tb_arch", *args, "-o", exe,
                    *[directory / Path(s).name for s in SOURCES]], check=True)
    run = subprocess.run(["vvp", "-n", exe], capture_output=True, text=True, timeout=250)
    text = run.stdout + run.stderr
    if run.returncode == 0 and "PASS arch" in text:
        return None
    return next(line for line in text.splitlines() if "FATAL" in line).split(": ")[-1]


missed = []
session_mutants = {"session-keeps-old-owner", "handover-without-store"}
subprocess.run(["python3", str(here / "sessions_mutants.py")], check=True)
with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    for name, edit in {"control": None, **MUTATIONS}.items():
        for source in SOURCES:
            text = (here / Path(source).name).read_text() if (here / Path(source).name).exists() else Path(source).read_text()
            if edit and source == edit[0]:
                assert text.count(edit[1]) == 1, name
                text = text.replace(edit[1], edit[2])
            (tmp / Path(source).name).write_text(text)
        why = "directed RAM 0/1 session regression" if name in session_mutants else None
        if name not in session_mutants:
            for config in CONFIGS:
                why = simulate(tmp, config)
                if why:
                    break
        print(f"{name}: {why or 'PASS'}", flush=True)
        if (why is None) != (edit is None):
            missed.append(name)
if missed:
    raise SystemExit(f"unexpected outcome: {missed}")
print(f"DETECTED {len(MUTATIONS)}/{len(MUTATIONS)}")
