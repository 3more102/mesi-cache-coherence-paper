#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
compile() {
 "${IVERILOG:-iverilog}" -g2012 -s parameter_contract \
  -Pparameter_contract.PORTS="$1" -Pparameter_contract.LINE_WORDS="$2" \
  -Pparameter_contract.BUS_CYCLES="$3" -o "$tmp/sim" \
  "${MESI_CONTRACT_RTL:-rtl/mesi_multi.sv}" tb/tb_parameter_contract.sv
}
# All six documented configurations, including the deliberate latency clamp.
for ports in 2 4 8; do
 for words in 2 4; do
  for bus in -3 0 1 3 6; do
   compile "$ports" "$words" "$bus"
   "${VVP:-vvp}" "$tmp/sim" > "$tmp/out"
   grep '^RESPONSE ' "$tmp/out"
  done
 done
done
# A compile-only rejection is insufficient: require the exact runtime guard,
# a nonzero status, time zero, and no acknowledged request.
for ports in -1 0 1 2 3 4 5 7 8 9 16; do
 for words in -1 0 1 2 3 4 5 8 16; do
  if [[ "$ports" =~ ^(2|4|8)$ && "$words" =~ ^(2|4)$ ]]; then continue; fi
  compile "$ports" "$words" 3
  if "${VVP:-vvp}" "$tmp/sim" > "$tmp/out" 2>&1; then
   echo "Unexpected successful unsupported simulation: $ports/$words" >&2; exit 1
  fi
  grep -Fq "MESI_PARAMETER_CONTRACT: PORTS=$ports LINE_WORDS=$words; PORTS must be 2, 4 or 8; LINE_WORDS must be 2 or 4" "$tmp/out"
  grep -Eq 'Time: 0[[:space:]]+Scope:' "$tmp/out"
  if grep -q '^RESPONSE ' "$tmp/out"; then exit 1; fi
  printf 'REJECT ports=%s words=%s time=0\n' "$ports" "$words"
 done
done
