#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")"
if [[ $# -gt 1 ]]; then echo 'Usage: run_cycle_ledger.sh [new evidence directory]' >&2; exit 2; fi
if [[ $# -eq 1 ]]; then
 [[ ! -e "$1" ]] || { echo 'Evidence path must not exist' >&2; exit 2; }
 mkdir -p -- "$1"; tmp=$(cd -- "$1" && pwd)
else
 tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fi
for ports in 2 4; do
 for words in 2 4; do
  for latency in 1 3 6; do
   for seed in 1 173; do
    key="$ports-$words-$latency-$seed"
    "${IVERILOG:-iverilog}" -g2012 -s cycle_ledger \
     -Pcycle_ledger.PORTS="$ports" -Pcycle_ledger.LINE_WORDS="$words" \
     -Pcycle_ledger.BUS_CYCLES="$latency" -Pcycle_ledger.SEED="$seed" \
     -o "$tmp/sim" rtl/mesi_multi.sv tb/tb_cycle_ledger.sv
    "${VVP:-vvp}" "$tmp/sim" "+trace=$tmp/$key.csv" > "$tmp/capture.log"
    grep "^CAPTURE ports=$ports words=$words latency=$latency " "$tmp/capture.log"
    python3 analyze_cycle_ledger.py "$tmp/$key.csv" --ports "$ports" --words "$words" \
     --latency "$latency" --bursts 32 --random-cycles 5000 --json "$tmp/$key.json"
    raw=$(sha256sum "$tmp/$key.csv"); parsed=$(sha256sum "$tmp/$key.json")
    printf 'DIGEST %s raw=%s ledger=%s\n' "$key" "${raw%% *}" "${parsed%% *}"
   done
  done
 done
done
python3 run_cycle_ledger_controls.py "$tmp/4-4-3-1.csv"
python3 summarize_cycle_ledger.py "$tmp" "$tmp/summary.csv"
summary=$(sha256sum "$tmp/summary.csv")
printf 'SUMMARY sha256=%s\n' "${summary%% *}"
rm -f "$tmp/sim" "$tmp/capture.log"
