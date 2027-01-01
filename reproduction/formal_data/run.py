#!/usr/bin/env python3
"""Native bounded SAT matrix with explicit scenario constraints and controls."""
import argparse,concurrent.futures,os,re,subprocess
from pathlib import Path
here=Path(__file__).resolve().parent
parser=argparse.ArgumentParser()
parser.add_argument("--out",required=True,type=Path)
parser.add_argument("--jobs",default=1,type=int)
parser.add_argument("--timeout",default=240,type=int)
opts=parser.parse_args()
out=opts.out.resolve();out.mkdir(parents=True,exist_ok=False)
base=(here.parent/"rtl/mesi_multi.sv").read_text()
jobs=[
 ("p2-w2-all-address-pattern",2,2,6,"pattern",None),
 ("p2-w4-all-address-pattern",2,4,6,"pattern",None),
 ("p4-w2-directed-eviction",4,2,10,"eviction",None),
 ("p4-w4-directed-eviction",4,4,10,"eviction",None),
 ("p4-w4-directed-sharing",4,4,12,"sharing",None),
 ("mutant-dirty-eviction",4,4,7,"bits",("mem[{tags[owner][slot],slot}]<=cache[owner][slot];","/* omitted */")),
 ("mutant-peer-forwarding",4,4,7,"bits",("if(!dirty_peer) refill=cache[peer][slot];","/* omitted */"))]
def run(job):
 name,p,w,depth,mode,mutation=job
 d=out/name;d.mkdir()
 source=base
 if mutation:
    old,new=mutation
    if source.count(old)!=1:raise RuntimeError(f"{name}: unexpected source")
    source=source.replace(old,new)
 monitor=(here/("monitor_bits.svh" if mode=="bits" else "monitor.svh")).read_text()
 assert source.count("endmodule")==1
 (d/"dut.sv").write_text(source.replace("endmodule",monitor+"\nendmodule"))
 (d/"harness.sv").write_bytes((here/"harness.sv").read_bytes())
 top="formal_data" if mode=="pattern" else "mesi_multi"
 script="read_verilog -formal -sv dut.sv"+(" harness.sv" if mode=="pattern" else "")+"\n"
 script+=f"chparam -set PORTS {p} -set LINE_WORDS {w} -set BUS_CYCLES 1 {top}\nprep -top {top}"+(" -flatten" if mode=="pattern" else "\ndelete -output o:*\nopt_clean")+"\nasync2sync\nchformal -lower\nmemory_map\nopt -full\n"
 if mode=="bits":script+="techmap\nopt -full\n"
 script+=f"sat -set-assumes -prove-asserts -verify -seq {depth} -timeout {opts.timeout}"
 if mode=="eviction":
    script+=f" -set rst 0 -set-at 1 rst 1 -set req_valid 0 -set-at 2 req_valid 1 -set-at 4 req_valid 1 -set-at 7 req_valid 4 -set req_write 0 -set-at 2 req_write 1 -set-at 4 req_write 1 -set req_addr 0 -set-at 4 req_addr {4*w}"
 elif mode=="sharing":
    script+=" -set rst 0 -set-at 1 rst 1 -set req_valid 0 -set-at 2 req_valid 1 -set-at 4 req_valid 2 -set-at 6 req_valid 2 -set-at 8 req_valid 4 -set-at 10 req_valid 8 -set req_write 0 -set-at 2 req_write 1 -set-at 6 req_write 2 -set req_addr 0 -set-at 6 req_addr 64 -set-at 10 req_addr 262144"
 if mutation:script+=" -dump_vcd counterexample.vcd"
 (d/"run.ys").write_text(script+"\n")
 with (d/"stderr.log").open("w") as err:
    proc=subprocess.run([os.environ.get("YOSYS","yosys"),"-ql","yosys.log","run.ys"],cwd=d,stderr=err)
 log=(d/"yosys.log").read_text()
 if "SAT proof finished - no model found: SUCCESS!" in log and proc.returncode==0:
    status="PASS" if not mutation else "UNEXPECTED_PASS"
 elif "SAT proof finished - model found: FAIL!" in log and proc.returncode!=0:
    status="EXPECTED_COUNTEREXAMPLE" if mutation else "COUNTEREXAMPLE"
 else:status="UNRESOLVED"
 size=re.search(r"Solving problem with (\d+) variables and (\d+) clauses",log)
 row=f"{name} ports={p} words={w} latency=1 depth={depth} {status}"
 print(row,flush=True)
 (d/"size.txt").write_text(f"vars={size[1] if size else 0} clauses={size[2] if size else 0}\n")
 return row
with concurrent.futures.ThreadPoolExecutor(max_workers=opts.jobs) as pool:
 rows=list(pool.map(run,jobs))
(out/"outcomes.txt").write_text("\n".join(rows)+"\n")
if any(not row.endswith((" PASS"," EXPECTED_COUNTEREXAMPLE")) for row in rows):raise SystemExit(1)
