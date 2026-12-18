#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for l in 1 3 6; do
 "${IVERILOG:-iverilog}" -g2012 -s check -Pcheck.LINE_WORDS=4 -Pcheck.BUS_CYCLES=$l -o "$tmp/sim" rtl/mesi_multi.sv tb/tb_independent.sv
 "${VVP:-vvp}" "$tmp/sim" > "$tmp/results"
 grep -E 'PASS.*1341|PASS.*1,341' "$tmp/results"
done
