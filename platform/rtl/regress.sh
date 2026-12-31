#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
legacy="${LEGACY:-../../reproduction/rtl/mesi_multi.sv}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
run() {
    local args=() x
    for x in "$@"; do args+=("-Ptb_scalable.$x"); done
    "${IVERILOG:-iverilog}" -g2012 -s tb_scalable "${args[@]}" -o "$tmp/sim" \
        mesi_scalable.sv tb_scalable.sv "$legacy"
    "${VVP:-vvp}" "$tmp/sim" | sed '/\$finish called/d'
}
run
run P=4 B=1 L=4
run P=4 B=6
run DIFF=0 L=1 SETS=8 P=2 D=16 M=1
for proto in 0 1 2; do
    run DIFF=0 PROTO=$proto P=2 W=2 M=3 D=16 A=5 SETS=2 R=0 ARB=0
    run DIFF=0 PROTO=$proto P=4 W=2 M=1 D=8 A=6 SETS=2 R=1 ARB=1
    run DIFF=0 PROTO=$proto P=8 W=2 M=2 D=32 A=6 SETS=2 R=2 ARB=2
    run DIFF=0 PROTO=$proto P=16 W=1 M=4 D=8 A=6 SETS=2 L=4 ARB=3
done
for arb in 0 1 2 3; do
    for words in 1 2; do
        "${IVERILOG:-iverilog}" -g2012 -s tb_policy -Ptb_policy.L="$words" \
            -Ptb_policy.ARB="$arb" -Ptb_policy.R=$((arb%3)) \
            -o "$tmp/sim" mesi_scalable.sv tb_policy.sv
        "${VVP:-vvp}" "$tmp/sim" | sed '/\$finish called/d'
    done
done
