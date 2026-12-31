#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
for words in 2 4; do
 python3 generate_exhaustive_traces.py --words "$words" "$tmp/vectors$words"
 hash=$(sha256sum "$tmp/vectors$words")
 printf 'VECTORS words=%s sha256=%s\n' "$words" "${hash%% *}"
done
PYTHONOPTIMIZE=0 python3 verify_exhaustive_model.py
for words in 2 4; do
 for latency in 1 3 6; do
  "${IVERILOG:-iverilog}" -g2012 -s exhaustive_replay \
    -Pexhaustive_replay.LINE_WORDS="$words" -Pexhaustive_replay.BUS_CYCLES="$latency" \
    -o "$tmp/sim" rtl/mesi_multi.sv tb/tb_exhaustive_replay.sv
  "${VVP:-vvp}" "$tmp/sim" "+vectors=$tmp/vectors$words" > "$tmp/result"
  grep -E "^PASS words=$words latency=$latency " "$tmp/result"
 done
done
python3 run_exhaustive_mutants.py "$tmp/vectors2"
