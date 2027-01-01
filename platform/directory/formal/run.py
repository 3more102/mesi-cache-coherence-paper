#!/usr/bin/env python3
"""Instrument disposable copies of the directory RTL and run one SBY job."""
import argparse
from pathlib import Path
import re
import subprocess
import sys

here = Path(__file__).resolve().parent
rtl = here.parent
sys.path.insert(0, str(rtl))
from mutations import MUTATIONS, PROGRESS_MUTATIONS  # noqa: E402
MUTATIONS = {**MUTATIONS, **PROGRESS_MUTATIONS}

p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--out", type=Path, required=True)
p.add_argument("--mode", choices=("prove", "bmc", "cover"), default="prove")
p.add_argument("--depth", type=int, default=2)
p.add_argument("--mutant", choices=("none", *MUTATIONS), default="none")
p.add_argument("--timeout", type=int, default=3000)
p.add_argument("--progress", action="store_true", help="add the end-to-end response bound")
p.add_argument("--progress-core", type=int,
               help="restrict the ghost rank/age assertions to one core (requires --progress)")
p.add_argument("--progress-balanced-peer-max", action="store_true",
               help="balance the exact contested-bank peer-max reduction (requires --progress)")
p.add_argument("--solver", choices=("yices", "z3"), default="yices")
for name, value in dict(PORTS=2, BANKS=1, LINE_WORDS=2, SETS=2, AW=3, DW=2,
                        HOP=1, MEM_CYCLES=0, GRAIN=1, PROTOCOL=1,
                        HOLD=0, GAP=0, RIDE=3, ORDERED=0).items():
    p.add_argument("--" + name, type=int, default=value)
a = p.parse_args()
if a.progress_core is not None:
    if not a.progress:
        p.error("--progress-core requires --progress")
    if not 0 <= a.progress_core < a.PORTS:
        p.error("--progress-core must be in range [0, PORTS)")
if a.progress_balanced_peer_max and not a.progress:
    p.error("--progress-balanced-peer-max requires --progress")
names = "PORTS BANKS LINE_WORDS SETS AW DW HOP MEM_CYCLES GRAIN PROTOCOL HOLD GAP RIDE ORDERED".split()
params = " ".join(f"-set {n} {getattr(a, n)}" for n in names)


def once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f"instrumentation site changed: {old!r}")
    return text.replace(old, new)


def ports(decl, conn):
    return ("".join(",\n    " + d for d in decl), "".join(f",.{c}({e})" for c, e in conn))


files = {n: (rtl / n).read_text() for n in ("dir_l1.sv", "dir_bank.sv", "mesi_directory.sv")}
if a.mutant != "none":
    name, old, new = MUTATIONS[a.mutant]
    files[name] = once(files[name], old, new)

decl, conn = ports(
    ["input wire [AW-1:0] f_watch", "output wire [2:0] f_st",
     "output wire [DW-1:0] f_word,f_vbword,f_cdata,f_loadword",
     "output wire f_vb,f_pending,f_commit,f_load", "output wire [1:0] f_fsm",
     "output wire fl_turn", "output wire [15:0] fl_hold,fl_left"],
    [("f_watch", "f_watch"), ("f_st", "f_st[3*p+:3]"), ("f_fsm", "f_fsm[2*p+:2]"),
     ("fl_turn", "fl_turn[p]"), ("fl_hold", "fl_hold[16*p+:16]"), ("fl_left", "fl_left[16*p+:16]")]
    + [(n, f"{n}[DW*p+:DW]") for n in ("f_word", "f_vbword", "f_cdata", "f_loadword")]
    + [(n, f"{n}[p]") for n in ("f_vb", "f_pending", "f_commit", "f_load")])
l1 = once(files["dir_l1.sv"], "output wire local_hit\n);", "output wire local_hit" + decl + "\n);")
l1 = once(l1, "endmodule", (here / "l1.svh").read_text() + "\nendmodule")
top = once(files["mesi_directory.sv"], ".local_hit(ev_hit[p]));", ".local_hit(ev_hit[p])" + conn + ");")

decl, conn = ports(
    ["input wire [AW-1:0] f_watch", "output wire f_owned,f_sup,f_closed",
     "output wire [IW-1:0] f_info", "output wire [DW-1:0] f_memw,f_grw,f_dataw",
     "output wire [AW-OFF-1:0] f_line", "output wire [2:0] f_fsm,f_gs",
     "output wire [PW-1:0] f_src", "output wire [1:0] f_kind",
     "output wire [PORTS-1:0] f_pend,f_riders", "output wire [15:0] f_turn,f_left"],
    [("f_watch", "f_watch"), ("f_owned", "fb_owned[b]"), ("f_sup", "fb_sup[b]"), ("f_closed", "fb_closed[b]"),
     ("f_info", "fb_info[IWF*b+:IWF]"), ("f_line", "fb_line[LA*b+:LA]"),
     ("f_fsm", "fb_fsm[3*b+:3]"), ("f_gs", "fb_gs[3*b+:3]"),
     ("f_src", "fb_src[PWF*b+:PWF]"), ("f_kind", "fb_kind[2*b+:2]"),
     ("f_pend", "fb_pend[PORTS*b+:PORTS]"), ("f_riders", "fb_riders[PORTS*b+:PORTS]"),
     ("f_turn", "fb_turn[16*b+:16]"), ("f_left", "fb_left[16*b+:16]")]
    + [(f"f_{n}", f"fb_{n}[DW*b+:DW]") for n in ("memw", "grw", "dataw")])
bank = once(files["dir_bank.sv"], "output wire busy\n);", "output wire busy" + decl + "\n);")
bank = once(bank, "PROTOCOL=1, OFF=1,\n", "PROTOCOL=1, OFF=1, INDEX=0,\n")
bank = once(bank, "endmodule", (here / "bank.svh").read_text() + "\nendmodule")
top = once(top, ".busy(bank_busy[b]));", ".busy(bank_busy[b])" + conn + ");")
top = once(top, ".ORDERED(ORDERED)) bank(", ".ORDERED(ORDERED),.INDEX(b)) bank(")
# Declare observers before the instances that drive them.
props = (here / "top.svh").read_text()
cut = props.index("// Select the home")
top = once(top, "    genvar p,b;", props[:cut] + "    genvar p,b;")
progress = (here / "progress.svh").read_text() if a.progress else ""
if a.progress_balanced_peer_max:
    # Keep the exact maximum while shortening the generated comparator depth.
    old = """  reg [15:0] most, count;
  integer n;
  always @* begin
    most=0; count=0;
    for(n=0;n<PORTS;n=n+1) begin
      if(pend[n] && f_wait[16*(n*BANKS+gb)+:16]>most) most=f_wait[16*(n*BANKS+gb)+:16];
      count=count+riders[n];
    end
  end"""
    capacity = 1
    while capacity < a.PORTS:
        capacity *= 2
    tree = []
    previous = []
    for index in range(capacity):
        name = f"f_peer_max_0_{index}"
        value = (
            f"(pend[{index}] ? f_wait[16*({index}*BANKS+gb)+:16] : 16'd0)"
            if index < a.PORTS else "16'd0"
        )
        tree.append(f"  wire [15:0] {name} = {value};")
        previous.append(name)
    level = 1
    while len(previous) > 1:
        current = []
        for index in range(0, len(previous), 2):
            name = f"f_peer_max_{level}_{index // 2}"
            left, right = previous[index:index + 2]
            tree.append(f"  wire [15:0] {name} = {left}>{right} ? {left} : {right};")
            current.append(name)
        previous = current
        level += 1
    balanced = "\n".join(tree + [
        "  wire [15:0] most;",
        f"  assign most = {previous[0]};",
        "  reg [15:0] count;",
        "  integer n;",
        "  always @* begin",
        "    count=0;",
        "    for(n=0;n<PORTS;n=n+1) count=count+riders[n];",
        "  end",
    ])
    progress = once(progress, old, balanced)
if a.progress_core is not None:
    progress = once(
        progress,
        "if(st!=0) assert(f_rank>=1 && age+f_rank<=FK);",
        f"if(st!=0 && gp=={a.progress_core}) assert(f_rank>=1 && age+f_rank<=FK);",
    )
    progress = once(
        progress,
        "if(st!=0) assert(age<FK);",
        f"if(st!=0 && gp=={a.progress_core}) assert(age<FK);",
    )
top = once(top, "endmodule", props[cut:] + progress + "\nendmodule")

out = a.out.resolve()
out.mkdir(parents=True, exist_ok=False)
(out / "design.sv").write_text(l1 + bank + top)
define = "-D COVERS" if a.mode == "cover" else ""
expect = "fail" if a.mutant != "none" else "pass"
(out / "job.sby").write_text(f"""[options]
mode {a.mode}
depth {a.depth}
timeout {a.timeout}
expect {expect}

[engines]
smtbmc --unroll {a.solver}

[script]
read -formal -sv {define} design.sv
chparam {params} mesi_directory
prep -top mesi_directory -flatten
delete -output o:*
opt_clean
memory_map
opt -full

[files]
design.sv
""")
with (out / "sby.log").open("w") as log:
    code = subprocess.run(["sby", "-f", "job.sby"], cwd=out, stdout=log,
                          stderr=subprocess.STDOUT).returncode
text = (out / "sby.log").read_text()
label = f"{a.solver} {a.mode}{' progress' if a.progress else ''}" \
        f"{f' core={a.progress_core}' if a.progress_core is not None else ''}" \
        f"{' balanced-peer-max' if a.progress_balanced_peer_max else ''}" \
        f" depth={a.depth} mutant={a.mutant} {params.replace('-set ', '')}"
if a.mode == "cover":
    reached = set(re.findall(r"Reached cover statement in step \d+ at .*?: (\S+)", text))
    label += f" covers={len(reached)}"
if a.mutant != "none":
    hit = [line.split("design.sv:")[-1].split(".")[0] for line in text.splitlines()
           if "failed assertion" in line and "design.sv:" in line]
    source = (out / "design.sv").read_text().splitlines()
    if not hit:
        code = code or 1
    else:
        label += " violated: " + source[int(hit[0]) - 1].strip()
print(("OK " if code == 0 else "NOT OK ") + label, flush=True)
sys.exit(code)
