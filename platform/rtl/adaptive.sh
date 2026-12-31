#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
monitor="${MONITOR:-../detector/sharing_monitor.sv}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for p in 2 4 8; do
    for mode in ENABLE=0 ENABLE=1 GATE=255; do
        "${IVERILOG:-iverilog}" -g2012 -s tb_adaptive -Ptb_adaptive.P="$p" \
            -Ptb_adaptive.W="$p" -Ptb_adaptive."$mode" -o "$tmp/sim" \
            mesi_scalable.sv adaptive_bridge.sv "$monitor" tb_adaptive.sv
        "${VVP:-vvp}" "$tmp/sim" | sed '/\$finish called/d'
    done
done
