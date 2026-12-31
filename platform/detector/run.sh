#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
sim=$(mktemp)
trap 'rm -f "$sim"' EXIT
iverilog -g2012 -s test -o "$sim" sharing_monitor.sv tb.sv
vvp "$sim"
