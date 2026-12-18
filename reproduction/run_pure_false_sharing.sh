#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for ports in 2 4; do
 for latency in 1 3 6; do
  "${IVERILOG:-iverilog}" -g2012 -s tb_scale -Ptb_scale.LINE_WORDS=4 -Ptb_scale.PORTS=$ports -Ptb_scale.BUS_CYCLES=$latency -o "$tmp/sim" rtl/mesi_multi.sv tb/tb_scale.sv
  "${VVP:-vvp}" "$tmp/sim" > "$tmp/r"
  grep -qx 'PASS 128 measured store responses' "$tmp/r"
  if [[ $ports == 2 && $latency == 1 ]]; then head -n1 "$tmp/r"; fi
  sed -n '2,3p' "$tmp/r"
 done
done
