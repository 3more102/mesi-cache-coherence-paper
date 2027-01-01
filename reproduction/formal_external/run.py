#!/usr/bin/env python3
"""Bounded external-interface SAT checks; outputs segregated from archive."""
import argparse, concurrent.futures, os, re, subprocess
from pathlib import Path

here = Path(__file__).resolve().parent
rtl = here.parent / "rtl/mesi_multi.sv"
parser = argparse.ArgumentParser()
parser.add_argument("--out", required=True, type=Path)
parser.add_argument("--jobs", default=2, type=int)
parser.add_argument("--timeout", default=120, type=int)
opts = parser.parse_args()
out = opts.out.resolve()
out.mkdir(parents=True, exist_ok=False)
base = rtl.read_text()
jobs = [(f"p{p}-w{w}-l{l}", p,w,l,18 if l==6 else 12, None)
        for p in (2,4) for w in (2,4) for l in (1,3,6)]
jobs += [("mutant-wrong-response",4,4,1,8,
          ("resp_valid[owner]<=1; ownership<=wr;", "resp_valid[(owner+1)%PORTS]<=1; ownership<=wr;")),
         ("mutant-fixed-priority",4,4,1,8,
          ("candidate=turn+scan;", "candidate=scan;"))]
def run(item):
    name,p,w,l,depth,mutation=item
    work=out/name
    work.mkdir()
    source=base
    if mutation:
        old,new=mutation
        if source.count(old)!=1: raise RuntimeError(f"{name}: mutation not unique")
        source=source.replace(old,new)
    (work/"dut.sv").write_text(source)
    (work/"harness.sv").write_bytes((here/"harness.sv").read_bytes())
    script=f"""read_verilog -formal -sv dut.sv harness.sv
chparam -set PORTS {p} -set LINE_WORDS {w} -set BUS_CYCLES {l} formal_external
prep -top formal_external -flatten
async2sync
chformal -lower
memory_map
opt -full
sat -set-assumes -prove-asserts -verify -seq {depth} -timeout {opts.timeout} -show-ports -dump_vcd counterexample.vcd
"""
    (work/"run.ys").write_text(script)
    with (work/"stderr.log").open("w") as err:
        proc=subprocess.run([os.environ.get("YOSYS","yosys"),"-ql","yosys.log","run.ys"],cwd=work,stderr=err)
    log=(work/"yosys.log").read_text()
    if "SAT proof finished - no model found: SUCCESS!" in log and proc.returncode==0:
        status="PASS" if not mutation else "UNEXPECTED_PASS"
    elif "SAT proof finished - model found: FAIL!" in log and proc.returncode!=0:
        status="EXPECTED_COUNTEREXAMPLE" if mutation else "COUNTEREXAMPLE"
    else:
        status="UNRESOLVED"
    # Mechanical extraction of SAT size, not a timing comparison.
    size=re.search(r"Solving problem with (\d+) variables and (\d+) clauses",log)
    return f"{name} ports={p} words={w} latency={l} depth={depth} {status} vars={size[1] if size else 0} clauses={size[2] if size else 0}"
with concurrent.futures.ThreadPoolExecutor(max_workers=opts.jobs) as pool:
    rows=list(pool.map(run,jobs))
for row in rows:print(row)
(out/"outcomes.txt").write_text("\n".join(rows)+"\n")
if any((" PASS " not in row and " EXPECTED_COUNTEREXAMPLE " not in row) for row in rows):
    raise SystemExit(1)
