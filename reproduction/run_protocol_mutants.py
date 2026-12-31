#!/usr/bin/env python3
"""Demonstrate specific protocol blind spots in the earlier independent suite."""
import os
from pathlib import Path
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parent
ORIGINAL=(ROOT/"rtl/mesi_multi.sv").read_text()
IVERILOG=os.environ.get("IVERILOG","iverilog")
VVP=os.environ.get("VVP","vvp")
MUTANTS=(
    ("miss-grants-shared-instead-of-exclusive",
     (("state[owner][slot]<=wr ? M : (peer_count==0 ? E : S);",
       "state[owner][slot]<=wr ? M : S;"),),"STATE"),
    ("dirty-eviction-event-suppressed",
     (("state[owner][slot]<=I; writeback<=1; left<=LAT; phase<=SNOOP;",
       "state[owner][slot]<=I; writeback<=0; left<=LAT; phase<=SNOOP;"),),"EVENT"),
    ("dirty-eviction-intermediate-valid",
     (("state[owner][slot]<=I; writeback<=1; left<=LAT; phase<=SNOOP;",
       "state[owner][slot]<=S; writeback<=1; left<=LAT; phase<=SNOOP;"),),"STATE"),
    ("local-hit-event-suppressed",
     (("resp_valid[selected]<=1; local_hit<=1;","resp_valid[selected]<=1; local_hit<=0;"),),"EVENT"),
    ("ownership-event-suppressed",
     (("resp_valid[owner]<=1; ownership<=wr;","resp_valid[owner]<=1; ownership<=0;"),),"EVENT"),
    ("backing-memory-not-reset-after-first-reset",
     (("reg [1:0] phase;","reg [1:0] phase; reg initial_reset_seen=0;"),
      ("for(j=0;j<MEM_LINES;j=j+1) mem[j]<=0;",
       "if(!initial_reset_seen) for(j=0;j<MEM_LINES;j=j+1) mem[j]<=0; initial_reset_seen<=1;")),"MEMORY"),
)

def run(src,top,testbench,path):
    subprocess.run([IVERILOG,"-g2012","-s",top,"-o",str(path),str(src),str(ROOT/"tb"/testbench)],
                   check=True,timeout=60)
    return subprocess.run([VVP,str(path)],text=True,stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT,timeout=60)

with tempfile.TemporaryDirectory() as td:
    work=Path(td)
    for name,replacements,expected in MUTANTS:
        mutated=ORIGINAL
        for old,new in replacements:
            if mutated.count(old)!=1:
                raise RuntimeError(f"mutation anchor not unique: {name}")
            mutated=mutated.replace(old,new)
        if mutated==ORIGINAL:
            raise RuntimeError("mutation did not modify source")
        src=work/"mutant.sv";src.write_text(mutated)
        old=run(src,"check","tb_independent.sv",work/"old")
        if old.returncode or "PASS" not in old.stdout:
            raise RuntimeError(f"old suite did not accept {name}: {old.stdout}")
        new=run(src,"protocol_scoreboard","tb_protocol_scoreboard.sv",work/"new")
        if new.returncode==0 or f"{expected} cycle=" not in new.stdout:
            raise RuntimeError(f"new suite failed to reject {name} for {expected}: {new.stdout}")
        print(f"PASS {name}: old-independent=ACCEPT new-scoreboard=REJECT({expected})")
