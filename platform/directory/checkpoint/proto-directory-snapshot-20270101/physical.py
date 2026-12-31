#!/usr/bin/env python3
"""Matched Nangate45 mapping, ideal-clock STA and optional iCE40 routing.

Every design stores the same data: 16 lines of two bytes at home and four
two-byte lines per core, all in registers. Pre-layout and vectorless."""
import argparse
import concurrent.futures as cf
import csv
from pathlib import Path
import re
import subprocess
import sys

here = Path(__file__).resolve().parent
LIB_BLOB = "90e4afb274cfc6514c587c434c77903d554117d1"
p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--lib", type=Path, required=True)
p.add_argument("--out", type=Path, required=True)
p.add_argument("--jobs", type=int, default=2)
p.add_argument("--fpga-ports", type=int, nargs="*", default=[2, 4])
a = p.parse_args()
blob = subprocess.run(["git", "hash-object", a.lib], capture_output=True, text=True, check=True).stdout.strip()
if blob != LIB_BLOB:
    p.error(f"unexpected Liberty revision {blob}")
lib = a.lib.resolve()
DIR = [here / n for n in ("dir_l1.sv", "dir_bank.sv", "mesi_directory.sv")]
COMMON = "-set AW 5 -set DW 8 -set SETS 4 -set LINE_WORDS 2 -set MEM_CYCLES 0"
designs = []
for ports in (2, 4, 8, 16):
    n = f"-set PORTS {ports} {COMMON}"
    b = f" -set BANKS {min(4, ports // 2)}"
    designs += [
        (f"snoop_serial_p{ports}", ports, "mesi_scalable", [here.parent / "rtl/mesi_scalable.sv"], n),
        (f"snoop_parallel_p{ports}", ports, "mesi_snoop_parallel", [here / "mesi_snoop_parallel.sv"], n),
        (f"directory_p{ports}", ports, "mesi_directory", DIR, n + b),
        (f"directory_ride_p{ports}", ports, "mesi_directory", DIR, n + b + " -set RIDE 3")]
    if ports == 8:
        designs += [
            (f"directory_ride_stores_p{ports}", ports, "mesi_directory", DIR, n + b + " -set RIDE 1"),
            (f"directory_hold_p{ports}", ports, "mesi_directory", DIR, n + b + " -set HOLD 32 -set GAP 2"),
            (f"directory_coarse4_p{ports}", ports, "mesi_directory", DIR, n + b + " -set GRAIN 4")]
STA = """read_liberty {lib}
read_verilog net.v
link_design {top}
create_clock -name sys -period 10 [get_ports clk]
set inputs {{}}
foreach p [all_inputs] {{ if {{[get_property $p full_name] ne "clk"}} {{ lappend inputs $p }} }}
set_input_delay 1 -clock sys $inputs
set_output_delay 1 -clock sys [all_outputs]
set_load 0.01 [all_outputs]
report_checks -path_delay max -digits 4
report_checks -path_delay min -digits 4
set_power_activity -global -activity 0.1 -duty 0.5
report_power -digits 6
exit
"""


def lower(line):
    """OpenSTA 2.0.17 rejects a concatenation on the left of an assignment."""
    m = re.fullmatch(r"  assign \{ (.+) \} = (\d+)'([hdb])([0-9a-f]+);\n", line)
    if not m:
        if line.startswith("  assign {"):
            raise ValueError(f"cannot lower: {line}")
        return line
    bits = format(int(m[4], {"h": 16, "d": 10, "b": 2}[m[3]]), f"0{int(m[2])}b")
    out = []
    for part in m[1].split(", "):
        r = re.search(r"\[(\d+)(?::(\d+))?\]\s*$", part)
        size = abs(int(r[1]) - int(r[2])) + 1 if r and r[2] else 1
        out.append(f"  assign {part} = {size}'b{bits[:size]};\n")
        bits = bits[size:]
    if bits:
        raise ValueError(f"width mismatch: {line}")
    return "".join(out)


def run(cmd, cwd, log):
    with (cwd / log).open("w") as f:
        subprocess.run(cmd, cwd=cwd, stdout=f, stderr=subprocess.STDOUT, check=True)
    return (cwd / log).read_text()


def build(d):
    name, ports, top, files, params = d
    w = a.out.resolve() / name
    w.mkdir(parents=True, exist_ok=False)
    read = f"read_verilog -sv {' '.join(map(str, files))}; chparam {params} {top}"
    area = run(["yosys", "-p", f"{read}; synth -flatten -top {top} -noabc; dfflibmap -liberty {lib}; "
                f"abc -liberty {lib}; rename -top {top}; clean; stat -liberty {lib}; write_verilog -noattr -noexpr raw.v"], w, "area.log")
    (w / "net.v").write_text("".join(map(lower, (w / "raw.v").open())))
    (w / "sta.tcl").write_text(STA.format(lib=lib, top=top))
    sta = run(["sta", "-no_init", "-exit", "sta.tcl"], w, "timing.log")
    if re.search(r"^Error", sta, re.M):
        raise RuntimeError(f"{name}: STA error")
    setup, hold = map(float, re.findall(r"([-\d.]+) +slack \(", sta))
    power = re.findall(r"^Total +(\S+) +(\S+) +(\S+) +(\S+)", sta, re.M)[-1]
    row = dict(design=name, ports=ports,
               cells=re.findall(r"Number of cells:\s+(\d+)", area)[-1],
               flops=sum(map(int, re.findall(r"^ +S?DFF\w* +(\d+)", area[area.rindex("Number of cells"):], re.M))),
               area_um2=round(float(re.findall(r"Chip area for (?:top )?module .*: ([\d.]+)", area)[-1]), 3),
               period_proxy_ns=round(10 - setup, 4), hold_slack_ns=hold,
               dynamic_uW=round(1e6 * (float(power[0]) + float(power[1])), 2),
               leakage_uW=round(1e6 * float(power[2]), 2), ice_lut4="", ice_ff="", ice_lc="", ice_bram="", ice_fmax_MHz="")
    if ports in a.fpga_ports:
        ice = run(["yosys", "-p", f"{read}; synth_ice40 -flatten -top {top} -json fpga.json"], w, "ice.log")
        ice = ice[ice.rindex("Number of cells"):]
        row["ice_lut4"] = re.search(r"SB_LUT4 +(\d+)", ice)[1]
        row["ice_ff"] = sum(map(int, re.findall(r"SB_DFF\w* +(\d+)", ice)))
        route = run(["nextpnr-ice40", "--hx8k", "--package", "ct256", "--json", "fpga.json", "--asc", "routed.asc",
                     "--freq", "25", "--seed", "1", "--pcf-allow-unconstrained"], w, "route.log")
        if "Program finished normally" not in route:
            raise RuntimeError(f"{name}: routing failed")
        row["ice_lc"] = re.findall(r"ICESTORM_LC:\s+(\d+)/", route)[-1]
        row["ice_bram"] = re.findall(r"ICESTORM_RAM:\s+(\d+)/", route)[-1]
        row["ice_fmax_MHz"] = re.findall(r"Max frequency for clock .*: ([\d.]+) MHz", route)[-1]
    print(name, "done", file=sys.stderr, flush=True)
    return row


with cf.ThreadPoolExecutor(a.jobs) as pool:
    rows = list(pool.map(build, designs))
w = csv.DictWriter(sys.stdout, rows[0].keys(), lineterminator="\n")
w.writeheader()
w.writerows(rows)
