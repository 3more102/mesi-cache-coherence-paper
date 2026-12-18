#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sed 's/load_word(refill,addr\[OFFSET-1:0\])/load_word(mem[line],addr[OFFSET-1:0])/' rtl/mesi_multi.sv > "$tmp/stale.sv"
sed 's/invalidated_copies<=wr ? peer_count : 0;/invalidated_copies<=wr ? (peer_count!=0) : 0;/' rtl/mesi_multi.sv > "$tmp/count.sv"
sed 's/candidate=turn+scan;/candidate=scan;/' rtl/mesi_multi.sv > "$tmp/fixed.sv"
for mutant in stale count fixed; do
 "${IVERILOG:-iverilog}" -g2012 -s check -o "$tmp/sim" "$tmp/$mutant.sv" tb/tb_independent.sv
 if "${VVP:-vvp}" "$tmp/sim" > "$tmp/result" 2>&1; then echo "ESCAPED: $mutant";exit 1; fi
 case $mutant in stale) expected='stale/readback';; count) expected='invalidation';; fixed) expected='wrap grant';; esac
 printf '%s: ' "$mutant"; grep -m1 "$expected" "$tmp/result"
done
