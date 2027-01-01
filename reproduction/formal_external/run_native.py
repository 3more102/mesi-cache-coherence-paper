#!/usr/bin/env python3
"""Independent directed Icarus checks for the SAT negative controls."""
import os, subprocess, tempfile
from pathlib import Path
here=Path(__file__).resolve().parent
base=(here.parent/"rtl/mesi_multi.sv").read_text()
cases=[("original",None,None),
 ("wrong-response",("resp_valid[owner]<=1; ownership<=wr;","resp_valid[(owner+1)%PORTS]<=1; ownership<=wr;"),"NATIVE_WRONG_RESPONSE"),
 ("fixed-priority",("candidate=turn+scan;","candidate=scan;"),"NATIVE_GRANT_FAIRNESS")]
with tempfile.TemporaryDirectory() as tmp:
 for name,mutation,diagnostic in cases:
    p=Path(tmp)
    dut=base
    if mutation:
        old,new=mutation
        assert dut.count(old)==1
        dut=dut.replace(old,new)
    (p/"dut.sv").write_text(dut)
    subprocess.run([os.environ.get("IVERILOG","iverilog"),"-g2012","-s","tb_native","-o",str(p/"sim"),str(p/"dut.sv"),str(here/"tb_native.sv")],check=True)
    r=subprocess.run([os.environ.get("VVP","vvp"),str(p/"sim")],capture_output=True,text=True)
    if diagnostic is None:
        if r.returncode or "NATIVE_PASS" not in r.stdout: raise RuntimeError(r.stdout+r.stderr)
        print(next(line for line in r.stdout.splitlines() if line.startswith("NATIVE_PASS")))
    else:
        if not r.returncode or diagnostic not in r.stdout+r.stderr: raise RuntimeError(r.stdout+r.stderr)
        print(f"NATIVE_EXPECTED_REJECT {name} {diagnostic}")
