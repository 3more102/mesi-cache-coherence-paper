#!/usr/bin/env python3
"""Generic no-ABC synthesis and two native eight-interface gate replay checks."""
import argparse, concurrent.futures, csv, hashlib, json, os, subprocess, time
from pathlib import Path
HERE=Path(__file__).resolve().parent
RTL=HERE.parent/"rtl/mesi_multi.sv"
YOSYS=os.environ.get("YOSYS","yosys")
IV=os.environ.get("IVERILOG","iverilog")
VP=os.environ.get("VVP","vvp")
def checked(args,path,log,timeout=300):
    cap=subprocess.run(args,cwd=path,capture_output=True,text=True,timeout=timeout)
    (path/log).write_text(cap.stdout+cap.stderr)
    if cap.returncode: raise RuntimeError(f"{path.name} {log}: {cap.stdout+cap.stderr}")
    return cap.stdout
def replay(path,bench,w,l,mut=False):
    sim=f"{bench}.sim"
    checked([IV,"-g2012","-s",bench,f"-P{bench}.LINE_WORDS={w}",f"-P{bench}.BUS_CYCLES={l}","-o",sim,"reference.sv","gate.v",f"{bench}.sv"],path,f"{bench}.compile.log")
    t=time.perf_counter()
    cap=subprocess.run([VP,sim],cwd=path,capture_output=True,text=True,timeout=600)
    secs=time.perf_counter()-t
    (path/f"{bench}.log").write_text(cap.stdout+cap.stderr)
    (path/sim).unlink()
    if mut:
        if cap.returncode==0 or "GATE_OUTPUT_MISMATCH" not in cap.stdout+cap.stderr:
            raise RuntimeError(f"{path.name}: unexpected mutant outcome {cap.stdout+cap.stderr}")
        return "EXPECTED_REJECT mutant-copy-count GATE_OUTPUT_MISMATCH",secs
    rows=[s for s in cap.stdout.splitlines() if s.startswith("PASS ")]
    if cap.returncode or len(rows)!=1: raise RuntimeError(f"{path.name}: {cap.stdout+cap.stderr}")
    return rows[0],secs
def synth(job,out,directed_only=False):
    w,l,mut=job
    name="mutant-copy-count" if mut else f"p8-w{w}-l{l}"
    d=out/name;d.mkdir()
    original=RTL.read_text()
    src=original
    if mut:
        old="invalidated_copies<=wr ? peer_count : 0;"
        if src.count(old)!=1: raise RuntimeError("nonunique mutant anchor")
        src=src.replace(old,"invalidated_copies<=wr ? (peer_count & 3) : 0;")
    (d/"dut.sv").write_text(src)
    (d/"reference.sv").write_text(original)
    for bench in ("tb_directed8","tb_gate8"):
        (d/f"{bench}.sv").write_bytes((HERE/f"{bench}.sv").read_bytes())
    (d/"run.ys").write_text(f"""read_verilog -sv dut.sv
chparam -set PORTS 8 -set LINE_WORDS {w} -set BUS_CYCLES {l} mesi_multi
synth -top mesi_multi -flatten -noabc
check -assert
tee -o stat.json stat -json
rename mesi_multi mesi_gate
write_verilog -noattr gate.v
""")
    t=time.perf_counter();checked([YOSYS,"-ql","synth.log","run.ys"],d,"synth-stderr.log",timeout=600)
    synth_s=time.perf_counter()-t
    stat=json.loads((d/"stat.json").read_text())["modules"]["\\mesi_multi"]
    types=stat["num_cells_by_type"]
    seq=sum(v for k,v in types.items() if "DFF" in k)
    assert stat["num_cells"]==sum(types.values()) and seq>0 and stat["num_memories"]==0 and stat["num_processes"]==0
    assert all(k.startswith("$_") for k in types)
    print(f"SYNTH {name} cells={stat['num_cells']}",flush=True)
    direct,dt=replay(d,"tb_directed8",w,l,mut)
    print(f"DIRECTED {direct}",flush=True)
    random,rt=("",0.)
    if not mut and not directed_only:
        random,rt=replay(d,"tb_gate8",w,l)
        print(f"RANDOM {random}",flush=True)
    return (name,8,w,l,stat["num_cells"],seq,types.get("$_MUX_",0),stat["num_cells"]-seq,hashlib.sha256((d/"gate.v").read_bytes()).hexdigest()),direct,random,types,(name,synth_s,dt,rt)
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out",required=True,type=Path);p.add_argument("--jobs",type=int,choices=[1,2],default=1)
    p.add_argument("--words",nargs="+",type=int,choices=[2,4],default=[2,4])
    p.add_argument("--latencies",nargs="+",type=int,choices=[1,3,6],default=[1,3,6])
    p.add_argument("--no-mutant",action="store_true")
    p.add_argument("--directed-only",action="store_true")
    a=p.parse_args();out=a.out.resolve();out.mkdir(parents=True,exist_ok=False)
    jobs=[(w,l,False) for w in sorted(set(a.words)) for l in sorted(set(a.latencies))]
    if not a.no_mutant: jobs.append((4,3,True))
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
        all_results=list(pool.map(lambda j:synth(j,out,a.directed_only),jobs))
    with (out/"resources.csv").open("w") as f:
        writer=csv.writer(f,lineterminator="\n")
        writer.writerow(["case","ports","words","bus_cycles","generic_cells","sequential_bit_cells","mux_cells","nonsequential_cells","netlist_sha256"])
        writer.writerows(a[0] for a in all_results if not a[0][0].startswith("mutant"))
    (out/"directed.txt").write_text("\n".join(a[1] for a in all_results)+"\n")
    (out/"random.txt").write_text("\n".join(a[2] for a in all_results if a[2])+"\n")
    (out/"cell_types.json").write_text(json.dumps({a[0][0]:a[3] for a in all_results},indent=2,sort_keys=True)+"\n")
    with (out/"timing.csv").open("w") as f:
        writer=csv.writer(f,lineterminator="\n");writer.writerow(["case","synth_seconds","directed_sim_seconds","random_sim_seconds"]);writer.writerows(a[4] for a in all_results)
if __name__=="__main__":main()
