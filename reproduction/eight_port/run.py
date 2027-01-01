#!/usr/bin/env python3
"""Qualify 8-port experimental snooping support against two independent scoreboards."""
import argparse, hashlib, os, pathlib, subprocess, tempfile, concurrent.futures
ROOT=pathlib.Path(__file__).resolve().parents[1]
IV=os.environ.get("IVERILOG","iverilog")
VP=os.environ.get("VVP","vvp")
RTL=ROOT/"rtl/mesi_multi.sv"
def run(args, **kw):
    return subprocess.run([str(a) for a in args], cwd=ROOT, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=180, **kw)
def checked(args):
    r=run(args)
    if r.returncode: raise RuntimeError(r.stdout)
    return r.stdout
def select(out,prefix):
    lines=[line for line in out.splitlines() if line.startswith(prefix)]
    if len(lines)!=1: raise RuntimeError(out)
    return lines[0]
def compile(out, top, bench, words, latency, seed, source=RTL):
    checked([IV,"-g2012","-s",top,f"-P{top}.PORTS=8",f"-P{top}.LINE_WORDS={words}",f"-P{top}.BUS_CYCLES={latency}",f"-P{top}.SEED={seed}","-o",out,source,ROOT/"tb"/bench])
def capture(config,dest):
    words,lat,seed=config; key=f"8-{words}-{lat}-{seed}"
    dest=dest/key; dest.mkdir()
    sim=dest/"sim"
    compile(sim,"protocol_scoreboard","tb_protocol_scoreboard.sv",words,lat,seed)
    s=checked([VP,sim]); (dest/"scoreboard.log").write_text(s)
    qual=[select(s,"PASS "),select(s,"EIGHT_PORT_COVERAGE ")]
    compile(sim,"cycle_ledger","tb_cycle_ledger.sv",words,lat,seed)
    trace=dest/"trace.csv"; ledger=dest/"ledger.json"
    s=checked([VP,sim,f"+trace={trace}"]); (dest/"native.log").write_text(s)
    qual.append(select(s,"CAPTURE "))
    s=checked(["python3","analyze_cycle_ledger.py",trace,"--ports","8","--words",words,"--latency",lat,"--bursts",32,"--random-cycles",5000,"--json",ledger])
    qual.append(select(s,"PASS "))
    qual += [f"DIGEST {key} trace={hashlib.sha256(trace.read_bytes()).hexdigest()} ledger={hashlib.sha256(ledger.read_bytes()).hexdigest()}"]
    sim.unlink()
    return "\n".join(qual)
def controls(dest):
    original=RTL.read_text()
    mutants=(
      ("ignore-upper-four-sharers", "peer<PORTS;peer=peer+1", "peer<4;peer=peer+1","EVENT"),
      ("truncate-seven-invalidation-copies", "invalidated_copies<=wr ? peer_count : 0;", "invalidated_copies<=wr ? (peer_count & 3) : 0;","EVENT"),
      ("truncate-upper-port-arbitration", "if(selected<0 && req_valid[candidate])","if(selected<0 && candidate<4 && req_valid[candidate])","GRANT"),
      ("ignore-upper-four-invalidations", "if(match_peer[c]) state[c][slot]<=wr ? I : S;", "if(match_peer[c] && c<4) state[c][slot]<=wr ? I : S;","STATE"),
    )
    with tempfile.TemporaryDirectory() as tmp:
        tmp=pathlib.Path(tmp);sim=tmp/"sim";src=tmp/"mutant.sv"
        for name,old,new,expected in mutants:
            if original.count(old)!=1: raise RuntimeError(name)
            src.write_text(original.replace(old,new))
            compile(sim,"protocol_scoreboard","tb_protocol_scoreboard.sv",4,3,1,src)
            result=run([VP,sim])
            if result.returncode==0 or f"{expected} cycle=" not in result.stdout:
                raise RuntimeError(f"{name}: {result.stdout}")
            line=select(result.stdout,"FATAL:")
            (dest/f"mutant-{name}.log").write_text(result.stdout)
            # Avoid temporary tool paths in normalized summaries.
            print(f"REJECT {name} {line.split(': ',2)[2]}")
def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=pathlib.Path)
    parser.add_argument("--jobs",type=int,default=1,choices=(1,2,3))
    args=parser.parse_args();dest=args.output.resolve()
    dest.mkdir(parents=True,exist_ok=False)
    configs=[(w,l,s) for w in (2,4) for l in (1,3,6) for s in (1,173,353)]
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        for result in pool.map(lambda c:capture(c,dest),configs): print(result,flush=True)
    controls(dest)
if __name__=="__main__":main()
