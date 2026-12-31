#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
root=$PWD
export LIB=$(realpath "${1:?Specify Nangate45 typical Liberty}")
test "$(git hash-object "$LIB")" = 90e4afb274cfc6514c587c434c77903d554117d1
out=$(realpath -m "${2:-build/physical}")
export TOP=mesi_scalable
for design in ${DESIGNS:-direct two monitor off on}; do
  TOP=mesi_scalable
  flat=""
  opts="-set AW 3 -set DW 8 -set SETS 2"
  src="$root/platform/rtl/mesi_scalable.sv"
  if [[ $design == two ]]; then opts+=" -set WAYS 2"; fi
  if [[ $design == monitor ]]; then
    TOP=sharing_monitor
    opts="-set LINES 4 -set WORDS 2 -set PORTS 2"
    src="$root/platform/detector/sharing_monitor.sv"
  fi
  if [[ $design == off || $design == on ]]; then
    TOP=adaptive_bridge
    flat="-flatten"
    opts="-set ENABLE 0"
    if [[ $design == on ]]; then opts="-set ENABLE 1"; fi
    src+=" $root/platform/rtl/adaptive_bridge.sv $root/platform/detector/sharing_monitor.sv"
  fi
  mkdir -p "$out/$design"
  cd "$out/$design"
  read="read_verilog -sv $src; chparam $opts $TOP"
  yosys -p "$read; synth $flat -top $TOP -noabc; dfflibmap -liberty $LIB; abc -liberty $LIB; clean; stat -liberty $LIB; write_verilog -noattr -noexpr raw.v" > area.log
  python3 "$root/platform/physical/lower.py" < raw.v > net.v
  sta -no_init -exit "$root/platform/physical/sta.tcl" > timing.log 2>&1
  if grep -E '^Error' timing.log; then exit 1; fi
  yosys -p "$read; synth_ice40 -top $TOP -json fpga.json" > ice.log
  yowasp-nextpnr-ice40 --hx8k --package ct256 --json fpga.json --asc routed.asc --freq 25 --seed 1 --pcf-allow-unconstrained > route.log 2>&1
done
