#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for proto in 0 1 2; do
    "${IVERILOG:-iverilog}" -g2012 -s tb_protocol_semantics \
        -Ptb_protocol_semantics.PROTO="$proto" -o "$tmp/sim" \
        "${SCALABLE_RTL:-mesi_scalable.sv}" tb_protocol_semantics.sv
    "${VVP:-vvp}" "$tmp/sim"
done
