#!/usr/bin/env python3
"""Directed regressions for the session metadata and handover policy."""
from pathlib import Path
import subprocess
import tempfile

here = Path(__file__).resolve().parent
source = (here / "dir_bank.sv").read_text()
bench = here / "tb_session_directed.sv"
mutations = {
    "session-keeps-old-owner": (
        "end else if(stay) begin\n                    closed<=0;\n                    owned[x]<=0;",
        "end else if(stay) begin\n                    closed<=0;",
    ),
    "handover-without-store": (
        "&& rq_type[2*rider+:2]==GETM;",
        ";",
    ),
}

with tempfile.TemporaryDirectory() as td:
    td = Path(td)
    for ram in (0, 1):
        variants = {"control": source}
        for name, (old, new) in mutations.items():
            assert source.count(old) == 1, (name, old)
            variants[name] = source.replace(old, new)
        for name, bank in variants.items():
            work = td / f"{name}-ram{ram}"
            work.mkdir()
            (work / "dir_bank.sv").write_text(bank)
            exe = work / "sim"
            subprocess.run([
                "iverilog", "-g2012", "-s", "tb_session_directed",
                f"-Ptb_session_directed.RAM={ram}", "-o", str(exe),
                str(work / "dir_bank.sv"), str(bench),
            ], check=True)
            run = subprocess.run(["vvp", "-n", str(exe)], capture_output=True,
                                 text=True, timeout=30)
            passed = run.returncode == 0 and "PASS session" in run.stdout
            if (name == "control") != passed:
                raise SystemExit(
                    f"{name} RAM={ram}: unexpected result\n{run.stdout}{run.stderr}"
                )
            print(f"{name} RAM={ram}: {'PASS' if passed else 'rejected'}")
