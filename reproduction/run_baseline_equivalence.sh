#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base=baseline
sed 's/mesi_pair #(.BUS_CYCLES(BUS_CYCLES))/mesi_multi #(.PORTS(2),.BUS_CYCLES(BUS_CYCLES))/;s/,wb,local_done);/,wb,local_done,);/' "$base/tb/tb_mesi_pair.sv" > "$tmp/tb.sv"
for l in 1 3 6; do
  "${IVERILOG:-iverilog}" -g2012 -s tb_mesi_pair -Ptb_mesi_pair.BUS_CYCLES=$l -o "$tmp/old" "$base/rtl/mesi_pair.sv" "$base/tb/tb_mesi_pair.sv"
  "${IVERILOG:-iverilog}" -g2012 -s tb_mesi_pair -Ptb_mesi_pair.BUS_CYCLES=$l -o "$tmp/new" rtl/mesi_multi.sv "$tmp/tb.sv"
  for arg in "" +burst_sweep +contention +tag_trace; do
   "${VVP:-vvp}" "$tmp/old" $arg | sed '/\$finish called/d' > "$tmp/old.csv"
   "${VVP:-vvp}" "$tmp/new" $arg | sed '/\$finish called/d' > "$tmp/new.csv"
   diff -u "$tmp/old.csv" "$tmp/new.csv"
   printf 'PASS latency=%s scenario=%s matches baseline scoreboards and counters\n' "$l" "${arg:-baseline}"
  done
done
