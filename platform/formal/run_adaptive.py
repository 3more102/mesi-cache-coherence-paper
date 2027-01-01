#!/usr/bin/env python3
"""Generate and execute an isolated adaptive coherence formal job."""
import argparse
from pathlib import Path
import re
import shutil
import subprocess

def main():
    here = Path(__file__).resolve().parent
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--ports", type=int, choices=(2,4,8), default=2)
    p.add_argument("--enable", type=int, choices=(0,1), default=1)
    p.add_argument("--mode", choices=("bmc","prove","cover"), default="bmc")
    p.add_argument("--depth", type=int, default=32)
    p.add_argument("--generate-only", action="store_true")
    p.add_argument("--mutant", choices=("none","corrupt-copy","skip-copy"), default="none")
    a = p.parse_args()
    if a.depth < 2:
        p.error("depth must be at least two")
    if a.mode == "cover" and not a.enable:
        p.error("migration covers require ENABLE=1")
    if a.mutant != "none" and (a.mode != "bmc" or not a.enable):
        p.error("mutants require enabled adaptive BMC")
    if not a.generate_only:
        for tool in ("sby","yosys","z3"):
            if not shutil.which(tool):
                p.error(f"missing dependency: {tool}")
    out = a.out.resolve()
    out.mkdir(parents=True, exist_ok=False)
    bridge = (here.parent / "rtl/adaptive_bridge.sv").read_text()
    if bridge.count("endmodule") != 1:
        raise ValueError("unexpected bridge module layout")
    mutations = {
        "corrupt-copy": ("copy_data<=lo[DW*port_id+:DW];",
                         "copy_data<=~lo[DW*port_id+:DW];"),
        "skip-copy": ("phase<=cursor==WORDS-1 ? FINISH : SRC;",
                      "phase<=FINISH;"),
    }
    if a.mutant != "none":
        old, new = mutations[a.mutant]
        if bridge.count(old) != 1:
            raise ValueError("mutation site missing or ambiguous")
        bridge = bridge.replace(old, new)
    props = (here / "adaptive_properties.svh").read_text()
    (out / "bridge.sv").write_text(bridge.replace("endmodule", props+"\nendmodule\n"))
    shutil.copyfile(here.parent / "rtl/mesi_scalable.sv", out / "mesi_scalable.sv")
    shutil.copyfile(here.parent / "detector/sharing_monitor.sv", out / "sharing_monitor.sv")
    (out / "adaptive.sby").write_text(f"""[options]
mode {a.mode}
depth {a.depth}
expect {"pass" if a.mutant == "none" else "fail"}

[engines]
smtbmc --unroll z3

[script]
read -formal -sv mesi_scalable.sv sharing_monitor.sv bridge.sv
chparam -set PORTS {a.ports} -set ENABLE {a.enable} -set AW 2 -set DW 4 -set SETS 2 -set THRESHOLD 2 adaptive_bridge
prep -top adaptive_bridge -flatten
delete -output o:*
opt_clean
memory_map
opt -full

[files]
mesi_scalable.sv
sharing_monitor.sv
bridge.sv
""")
    if a.generate_only:
        print("GENERATED ONLY: no verification performed")
        return
    subprocess.run(["sby","adaptive.sby"], cwd=out, check=True)
    if a.mutant != "none":
        fail = out / "adaptive/FAIL"
        trace = out / "adaptive/engine_0/trace.vcd"
        if not fail.is_file() or not trace.is_file():
            raise RuntimeError("expected assertion failure and counterexample trace")
        target = ("assert(copy_data==" if a.mutant == "corrupt-copy"
                  else "assert(phase==SRC);")
        lines = [i for i, line in enumerate((out / "bridge.sv").read_text().splitlines(), 1)
                 if target in line]
        # Yosys can attribute an assertion to a multi-line source span
        # beginning on the preceding statement. Match the reported span,
        # not the internal assertion ID or just its starting line.
        spans = re.findall(r"at (?:[^\s]*\/)?bridge\.sv:(\d+)\.\d+-(\d+)\.\d+", fail.read_text())
        if len(lines) != 1 or not any(int(lo) <= lines[0] <= int(hi)
                                      for lo, hi in spans):
            raise RuntimeError("mutant failed at an unexpected assertion")
        print(f"DETECTED {a.mutant}: counterexample retained")
        return
    if not (out / "adaptive/PASS").is_file():
        raise RuntimeError("missing solver PASS marker")
    print(f"PASS {a.mode}: ports={a.ports}, enable={a.enable}, depth={a.depth}")

if __name__ == "__main__":
    main()
