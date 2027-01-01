#!/usr/bin/env python3
"""Prove the registered line-bit predecode remains consistent with line[2]."""
import argparse
from pathlib import Path
import shutil
import subprocess

here = Path(__file__).resolve().parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--out", type=Path, required=True)
args = parser.parse_args()

out = args.out.resolve()
out.mkdir(parents=True, exist_ok=False)
shutil.copy2(here.parent / "dir_bank.sv", out / "dir_bank.sv")
(out / "line_bit2.sby").write_text("""[options]
mode prove
depth 10
timeout 60

[engines]
abc pdr

[script]
read -formal -sv -D PREDECODE_FORMAL dir_bank.sv
chparam -set PORTS 2 -set BANKS 1 -set LINE_WORDS 1 -set AW 5 -set DW 8 -set OFF 1 -set RIDE 3 dir_bank
prep -top dir_bank -flatten

[files]
dir_bank.sv
""")
subprocess.run(["sby", "-f", "line_bit2.sby"], cwd=out, check=True)
