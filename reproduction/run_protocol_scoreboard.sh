#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
for ports in 2 4; do
 for words in 2 4; do
  for latency in 1 3 6; do
   for seed in 1 173; do
    "${IVERILOG:-iverilog}" -g2012 -s protocol_scoreboard \
      -Pprotocol_scoreboard.PORTS="$ports" -Pprotocol_scoreboard.LINE_WORDS="$words" \
      -Pprotocol_scoreboard.BUS_CYCLES="$latency" -Pprotocol_scoreboard.SEED="$seed" \
      -o "$tmp/sim" rtl/mesi_multi.sv tb/tb_protocol_scoreboard.sv
    "${VVP:-vvp}" "$tmp/sim" > "$tmp/result"
    grep -E "^PASS ports=$ports words=$words latency=$latency seed=$seed " "$tmp/result"
   done
  done
 done
done
