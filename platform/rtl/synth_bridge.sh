#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for e in 0 1; do
    "${YOSYS:-yosys}" -Q -p "
        read_verilog -sv mesi_scalable.sv adaptive_bridge.sv ${MONITOR:-../detector/sharing_monitor.sv}
        chparam -set ENABLE $e adaptive_bridge
        synth -flatten -top adaptive_bridge
        check -assert
        tee -o $tmp/net.json stat -json
    " > "$tmp/build.log" 2>&1 || { tail -50 "$tmp/build.log" >&2; exit 1; }
    python3 - "$tmp/net.json" "$e" <<'PY'
import json, sys
stats = json.load(open(sys.argv[1]))
top = stats["modules"]["\\adaptive_bridge"]
print("enable", sys.argv[2], "generic cells", top["num_cells"],
      "DFFs", sum(n for kind, n in top["num_cells_by_type"].items() if "DFF" in kind))
PY
done
