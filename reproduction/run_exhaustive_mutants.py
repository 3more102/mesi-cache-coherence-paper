#!/usr/bin/env python3
"""Native replay negative controls: temporary RTL only, expected failures."""
import os,sys,subprocess,tempfile
from pathlib import Path
root=Path(__file__).resolve().parent
src=(root/"rtl/mesi_multi.sv").read_text()
vectors=str(Path(sys.argv[1]).resolve())
mutants=(
 ("shared-write-skips-ownership","if(hit && (!req_write[selected] || state[selected][in_set]!=S)) begin",
  "if(hit) begin","RESPONSE"),
 ("dirty-read-omits-memory-writeback","if(dirty_peer && !wr) begin mem[line]<=refill; writeback<=1; end",
  "if(dirty_peer && !wr) begin mem[line]<=mem[line]; writeback<=0; end","EVENT"),
 ("fixed-priority","candidate=turn+scan;","candidate=scan;","GRANT"),
 ("local-read-always-word-zero","load_word(cache[selected][in_set],in_addr[OFFSET-1:0])",
  "load_word(cache[selected][in_set],{OFFSET{1'b0}})","DATA"),
)
with tempfile.TemporaryDirectory() as t:
    t=Path(t)
    for name,old,new,expected in mutants:
        if src.count(old)!=1:
            raise RuntimeError("mutation anchor not unique "+name)
        mutant=t/"mutant.sv";mutant.write_text(src.replace(old,new))
        sim=t/"sim"
        subprocess.run([os.environ.get("IVERILOG","iverilog"),"-g2012","-s","exhaustive_replay",
                        "-o",str(sim),str(mutant),str(root/"tb/tb_exhaustive_replay.sv")],check=True,timeout=60)
        r=subprocess.run([os.environ.get("VVP","vvp"),str(sim),f"+vectors={vectors}"],
                         text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=120)
        if not r.returncode or f"{expected} trace=" not in r.stdout:
            raise RuntimeError("unexpected mutation result "+name+" "+r.stdout)
        print(f"PASS {name}: REJECT({expected})")
