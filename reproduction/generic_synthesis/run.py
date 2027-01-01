#!/usr/bin/env python3
"""Generic no-ABC synthesis matrix and native external gate trace replay."""
import argparse,concurrent.futures,csv,hashlib,json,os,subprocess,time
from pathlib import Path
here=Path(__file__).resolve().parent
base=(here.parent/"rtl/mesi_multi.sv").read_text()
parser=argparse.ArgumentParser()
parser.add_argument("--out",required=True,type=Path)
parser.add_argument("--jobs",default=2,type=int)
parser.add_argument("--random",action="store_true",help="also replay 1050 cycles on p2-w2-l1")
opts=parser.parse_args();out=opts.out.resolve();out.mkdir(parents=True,exist_ok=False)
jobs=[(f"p{p}-w{w}-l{l}",p,w,l,False) for p in (2,4) for w in (2,4) for l in (1,3,6)]
jobs.append(("mutant-eviction",2,2,1,True))
def run(job):
 name,p,w,l,mut=job
 d=out/name;d.mkdir()
 source=base
 if mut:
    old="mem[{tags[owner][slot],slot}]<=cache[owner][slot];"
    assert source.count(old)==1
    source=source.replace(old,"/* omitted dirty writeback */")
 (d/"dut.sv").write_text(source)
 (d/"reference.sv").write_text(base)
 (d/"tb_directed.sv").write_bytes((here/"tb_directed.sv").read_bytes())
 script=f"""read_verilog -sv dut.sv
chparam -set PORTS {p} -set LINE_WORDS {w} -set BUS_CYCLES {l} mesi_multi
synth -top mesi_multi -flatten -noabc
check -assert
tee -o stat.json stat -json
rename mesi_multi mesi_gate
write_verilog -noattr gate.v
"""
 (d/"run.ys").write_text(script)
 t=time.perf_counter()
 with (d/"synth-stderr.log").open("w") as err:
    subprocess.run([os.environ.get("YOSYS","yosys"),"-ql","synth.log","run.ys"],cwd=d,stderr=err,check=True)
 synth_s=time.perf_counter()-t
 stat=json.loads((d/"stat.json").read_text())["modules"]["\\mesi_multi"]
 cells=stat["num_cells_by_type"]
 seq=sum(n for k,n in cells.items() if "DFF" in k)
 assert stat["num_cells"]==sum(cells.values()) and seq>0 and stat["num_memories"]==0 and stat["num_processes"]==0
 # Explicitly ensure there is only generic single-bit RTLIL logic (no memories or custom black boxes).
 assert all(k.startswith("$_") for k in cells)
 cmd=[os.environ.get("IVERILOG","iverilog"),"-g2012","-s","tb_directed",f"-Ptb_directed.PORTS={p}",f"-Ptb_directed.LINE_WORDS={w}",f"-Ptb_directed.BUS_CYCLES={l}","-o","sim","reference.sv","gate.v","tb_directed.sv"]
 with (d/"compile.log").open("w") as err:subprocess.run(cmd,cwd=d,stderr=err,check=True)
 t=time.perf_counter()
 capture=subprocess.run([os.environ.get("VVP","vvp"),"sim"],cwd=d,capture_output=True,text=True,timeout=300)
 sim_s=time.perf_counter()-t
 (d/"simulation.log").write_text(capture.stdout+capture.stderr)
 if mut:
    if not capture.returncode or "GATE_OUTPUT_MISMATCH" not in capture.stdout+capture.stderr:raise RuntimeError(f"{name}: unexpected control outcome")
    row="EXPECTED_REJECT mutant-eviction GATE_OUTPUT_MISMATCH"
 else:
    matches=[x for x in capture.stdout.splitlines() if x.startswith("PASS ")]
    if capture.returncode or len(matches)!=1:raise RuntimeError(f"{name}: {capture.stdout} {capture.stderr}")
    row=matches[0]
 print(row,flush=True)
 if opts.random and name=="p2-w2-l1":
    (d/"tb_gate.sv").write_bytes((here/"tb_gate.sv").read_bytes())
    cmd=[os.environ.get("IVERILOG","iverilog"),"-g2012","-s","tb_gate","-o","random-sim","reference.sv","gate.v","tb_gate.sv"]
    subprocess.run(cmd,cwd=d,check=True)
    cap=subprocess.run([os.environ.get("VVP","vvp"),"random-sim"],cwd=d,capture_output=True,text=True,timeout=600)
    (d/"random.log").write_text(cap.stdout+cap.stderr)
    if cap.returncode or not any(x.startswith("PASS ") for x in cap.stdout.splitlines()):raise RuntimeError("extended random replay failed")
 # Runtime is machine-dependent and deliberately outside the deterministic comparison.
 return (name,p,w,l,stat["num_cells"],seq,cells.get("$_MUX_",0),stat["num_cells"]-seq,hashlib.sha256((d/"gate.v").read_bytes()).hexdigest()),row,(name,synth_s,sim_s),cells
with concurrent.futures.ThreadPoolExecutor(max_workers=opts.jobs) as pool:
 results=list(pool.map(run,jobs))
with (out/"resources.csv").open("w") as f:
 writer=csv.writer(f);writer.writerow(["case","ports","words","bus_cycles","generic_cells","sequential_bit_cells","mux_cells","nonsequential_cells","netlist_sha256"]);writer.writerows(x[0] for x in results if not x[0][0].startswith("mutant"))
(out/"outcomes.txt").write_text("\n".join(x[1] for x in results)+"\n")
with (out/"timing.csv").open("w") as f:
 writer=csv.writer(f);writer.writerow(["case","synth_seconds","directed_sim_seconds"]);writer.writerows(x[2] for x in results)
(out/"cell_types.json").write_text(json.dumps({x[0][0]:x[3] for x in results},sort_keys=True,indent=2)+"\n")
