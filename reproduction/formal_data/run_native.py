#!/usr/bin/env python3
import os, subprocess, tempfile
from pathlib import Path
here=Path(__file__).resolve().parent
base=(here.parent/"rtl/mesi_multi.sv").read_text()
cases=[("original",None),("dirty-eviction",("mem[{tags[owner][slot],slot}]<=cache[owner][slot];","/* deliberately omitted writeback */")),
 ("peer-forwarding",("if(!dirty_peer) refill=cache[peer][slot];","/* deliberately omitted peer forwarding */"))]
with tempfile.TemporaryDirectory() as tmp:
 for name,mut in cases:
    p=Path(tmp);dut=base
    if mut:
        old,new=mut
        assert dut.count(old)==1
        dut=dut.replace(old,new)
    (p/"dut.sv").write_text(dut)
    subprocess.run([os.environ.get("IVERILOG","iverilog"),"-g2012","-s","tb_data","-o",str(p/"sim"),str(p/"dut.sv"),str(here/"tb_native.sv")],check=True)
    r=subprocess.run([os.environ.get("VVP","vvp"),str(p/"sim")],capture_output=True,text=True)
    if mut is None:
        if r.returncode or "NATIVE_PASS" not in r.stdout: raise RuntimeError(r.stdout+r.stderr)
        print(next(line for line in r.stdout.splitlines() if line.startswith("NATIVE_PASS")))
    else:
        if not r.returncode or "NATIVE_BAD_DATA" not in r.stdout+r.stderr: raise RuntimeError(r.stdout+r.stderr)
        print(f"NATIVE_EXPECTED_REJECT {name} NATIVE_BAD_DATA")
