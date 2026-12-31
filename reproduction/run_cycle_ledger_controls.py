#!/usr/bin/env python3
"""Negative controls for native captures and external ledger integrity."""
import csv,io,os,subprocess,sys,tempfile
from pathlib import Path
from analyze_cycle_ledger import analyze,LedgerError,FIELDS

ROOT=Path(__file__).resolve().parent
TRACE=Path(sys.argv[1])
CONFIG=dict(ports=4,words=4,latency=3,bursts=32,random_cycles=5000)

def run_rows(rows,expected,name):
    f=io.StringIO()
    writer=csv.DictWriter(f,fieldnames=FIELDS,lineterminator="\n")
    writer.writeheader();writer.writerows(rows);f.seek(0)
    try:analyze(f,**CONFIG)
    except LedgerError as exc:
        if expected not in str(exc):raise RuntimeError(f"unexpected rejection {name}: {exc}") from exc
        print(f"PASS trace-{name}: REJECT({expected})")
    else:raise RuntimeError(f"escaped trace negative control {name}")

with TRACE.open() as f:rows=list(csv.DictReader(f))
def cloned():return [dict(r) for r in rows]
nonreset=next(i for i,r in enumerate(rows) if r["reset"]=="0")
grant=next(i for i,r in enumerate(rows) if int(r["ready"],16))
resp=next(i for i,r in enumerate(rows) if int(r["valid"],16))
wb=next(i for i,r in enumerate(rows) if r["phase"]=="1" and r["writeback"]=="1" and int(r["valid"],16)==0)
wait_index,wait_port=next((i,p) for i in range(1,len(rows)) for p in range(4)
    if rows[i]["reset"]=="0" and rows[i-1]["reset"]=="0" and
       (int(rows[i-1]["req"],16)&~int(rows[i-1]["ready"],16))&(1<<p))
v=cloned();del v[nonreset+5];run_rows(v,"non-contiguous cycle","missing-cycle")
v=cloned();v[grant]["ready"]="f";run_rows(v,"round-robin grant","duplicate-grant")
v=cloned();v[wait_index]["data"]=f"{int(v[wait_index]['data'],16)^(1<<(32*wait_port)):032x}"
run_rows(v,"unstable waiting offer","changed-held-data")
v=cloned();v[nonreset]["postbusy"]=str(1-int(v[nonreset]["postbusy"]))
run_rows(v,"post-edge busy","wrong-busy")
v=cloned();v[wb]["writeback"]="0";run_rows(v,"dirty-eviction interval","missing-writeback")
v=cloned();p=(int(v[resp]["valid"],16).bit_length()-1)
v[resp]["response"]=f"{int(v[resp]['response'],16)^(1<<(32*p)):032x}"
run_rows(v,"architectural response data","response-corruption")
v=cloned();v[grant]["ready"]="x";run_rows(v,"unknown trace field","unknown-value")

# Actual compiled RTL mutations, not merely edited traces.
src=(ROOT/"rtl/mesi_multi.sv").read_text()
mutants=(
 ("fixed-priority","candidate=turn+scan;","candidate=scan;","round-robin grant"),
 ("extra-bus-service-cycle","value<=in_value; left<=LAT;","value<=in_value; left<=LAT+1;",
  "unexpected service interval"),
 ("ownership-event-suppressed","resp_valid[owner]<=1; ownership<=wr;",
  "resp_valid[owner]<=1; ownership<=0;","ownership accounting mismatch"),
)
with tempfile.TemporaryDirectory() as td:
    work=Path(td)
    for name,old,new,expected in mutants:
        if src.count(old)!=1:raise RuntimeError("mutation anchor not unique "+name)
        sv=work/"mutant.sv";sv.write_text(src.replace(old,new))
        sim=work/"sim";trace=work/"trace.csv"
        subprocess.run([os.environ.get("IVERILOG","iverilog"),"-g2012","-s","cycle_ledger",
                        "-o",str(sim),str(sv),str(ROOT/"tb/tb_cycle_ledger.sv")],check=True,timeout=60)
        native=subprocess.run([os.environ.get("VVP","vvp"),str(sim),f"+trace={trace}"],
                              text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=60)
        if native.returncode or "CAPTURE" not in native.stdout:
            raise RuntimeError("mutant did not complete native capture: "+name+" "+native.stdout)
        try:
            with trace.open() as f:analyze(f,**CONFIG)
        except LedgerError as exc:
            if expected not in str(exc):raise RuntimeError(f"unexpected rejection {name}: {exc}") from exc
            print(f"PASS native-{name}: REJECT({expected})")
        else:raise RuntimeError("escaped native mutant "+name)
