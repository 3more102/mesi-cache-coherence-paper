#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
export LC_ALL=C
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
flags=()
if [[ -n "${IVL_LIB:-}" ]]; then flags=(-B "$IVL_LIB"); fi
for n in 1 3 6; do
 "${IVERILOG:-iverilog}" "${flags[@]}" -g2012 -Wall -s tb_mesi_pair \
  -Ptb_mesi_pair.BUS_CYCLES="$n" -o "$work/sim" rtl/mesi_pair.sv tb/tb_mesi_pair.sv
 "${VVP:-vvp}" "$work/sim" +contention > "$work/$n.log"
 grep -qx 'PASS contention_checks=72' "$work/$n.log"
done
sed -n '1p' "$work/1.log"
for n in 1 3 6; do sed -n '2,3p' "$work/$n.log"; done
