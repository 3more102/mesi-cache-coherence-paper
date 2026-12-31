#!/usr/bin/env python3
"""Create disposable instrumented copies, preserving the reviewed RTL."""
from pathlib import Path
import argparse
import subprocess
import re

jobs = ("control", "scalable", "scaledcover", "word0", "cover", "mutant", "data")

here = Path(__file__).resolve().parent
parser = argparse.ArgumentParser()
parser.add_argument("--root", type=Path, default=here.parents[1])
parser.add_argument("--out", type=Path, default=here / "build")
parser.add_argument("jobs", nargs="*", default=jobs)
args = parser.parse_args()
rtl = (args.root / "reproduction/rtl/mesi_multi.sv").read_text()
assert rtl.count("endmodule") == 1
out = args.out.resolve()
out.mkdir(parents=True, exist_ok=True)
for job in args.jobs:
    if job not in jobs:
        parser.error(f"Unknown job {job}, choose from {jobs}")
    control = job in ("control", "scalable", "scaledcover")
    props = (here / "properties.svh").read_text()
    if not control:
        props += (here / "data.svh").read_text()
    source = rtl.replace("endmodule", props + "\nendmodule\n")
    if job in ("scalable", "scaledcover"):
        scaled = (args.root / "platform/rtl/mesi_scalable.sv").read_text()
        assert scaled.count("endmodule") == 1
        source = scaled.replace("endmodule", (here / "scalable.svh").read_text()+"\nendmodule\n")
    if job == "word0":
        # The legacy data monitor indexes set zero. Reuse it with a
        # constant watch address and no harness restrictions.
        start = props.index(" (* anyconst *)")
        stop = props.index(" reg [31:0] golden;")
        props = props[:start] + " wire [5:0] wa = 6'd0;\n" + props[stop:]
        props = props[:props.index("     cover(")] + "   end\n end\n"
        source = rtl.replace("endmodule", props + "endmodule\n")
        (out / "word0.sv").write_text(source)
        # Older Yosys emits native $assert cells and lacks chformal -lower.
        help_text = subprocess.check_output(["yosys", "-Q", "-T", "-p", "help chformal"], text=True)
        lower = "chformal -lower" if "-lower" in help_text else ""
        (out / "word0.ys").write_text(f"""read_verilog -formal -sv word0.sv
prep -top mesi_multi
delete -output o:*
opt_clean
async2sync
{lower}
memory_map
opt -full
sat -set-assumes -prove-asserts -verify -tempinduct -seq 1 -maxsteps 4
""")
        subprocess.run(["yosys", "-ql", "word0.log", "word0.ys"], cwd=out, check=True)
        if "Induction step proven: SUCCESS!" not in (out / "word0.log").read_text():
            raise RuntimeError("No successful word0 induction in Yosys log")
        print("word0 induction passed", flush=True)
        continue
    if not control:
        source += (here / "harness.sv").read_text()
    if job == "mutant":
        victim = "mem[{tags[owner][slot],slot}]<=cache[owner][slot];"
        assert source.count(victim) == 1
        source = source.replace(victim, "/* omitted dirty writeback */")
    (out / f"{job}.sv").write_text(source)
    mode = "prove" if control else "cover" if job == "cover" else "bmc"
    top = "mesi_multi" if control else "harness"
    parameters = ""
    if job in ("scalable", "scaledcover"):
        top = "mesi_scalable"
        parameters = "chparam -set AW 3 -set DW 4 -set SETS 2 -set MEM_CYCLES 1 mesi_scalable"
    depth = 15 if job == "scaledcover" else 5 if control else 8
    if job == "scaledcover":
        mode = "cover"
    (out / f"{job}.sby").write_text(f"""[options]
mode {mode}
depth {depth}
expect {'fail' if job == 'mutant' else 'pass'}

[engines]
smtbmc --unroll z3

[script]
read -formal -sv {job}.sv
{parameters}
prep -top {top} -flatten
delete -output o:*
opt_clean
memory_map
opt -full

[files]
{job}.sv
""")
    subprocess.run(["sby", "-f", f"{job}.sby"], cwd=out, check=True)

    if job == "mutant":
        line, = [n for n, code in enumerate(source.splitlines(), 1)
                 if "assert(load_word(mem[" in code]
        failure = (out / job / "FAIL").read_text()
        if f"mutant.sv:{line}." not in failure or not (out / job / "engine_0/trace.vcd").is_file():
            raise RuntimeError("Dirty eviction mutant failed for an unexpected reason")
    if job in ("cover", "scaledcover"):
        # SBY PASS summaries vary across releases and may list only traces.
        # Count unique reached property IDs in the engine output instead.
        log = (out / job / "logfile.txt").read_text()
        reached = len(set(re.findall(
            r"Reached cover statement at .*?\(([^()]+)\) in step \d+",
            log, flags=re.IGNORECASE)))
        if reached != source.count("cover("):
            raise RuntimeError(f"Incomplete cover set for {job}")
