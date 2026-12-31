#!/usr/bin/env bash
# Run from any directory; retain independent archived reference comparisons.
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C
for tool in bash python3 iverilog vvp "${CXX:-g++}" yosys sby z3 sha256sum diff; do
    command -v "$tool" >/dev/null || { echo "Missing dependency: $tool" >&2; exit 127; }
done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo '=== Original reproduction ==='
bash reproduce.sh
(cd reproduction && sha256sum -c SHA256SUMS)
echo '=== Independent verification ==='
bash reproduce_protocol.sh
bash reproduce_exhaustive.sh
bash reproduce_cycle_ledger.sh
echo '=== Scalable RTL ==='
bash platform/rtl/regress.sh | tee "$tmp/scalable.txt"
diff -u platform/rtl/scalable.txt "$tmp/scalable.txt"
echo '=== Protocol model ==='
bash platform/model/run.sh
echo '=== Sharing monitor ==='
bash platform/detector/run.sh
echo '=== Formal verification ==='
python3 platform/formal/run.py --out "$tmp/formal"
(cd "$tmp/formal" && sha256sum -c "$OLDPWD/platform/formal/evidence/generated.sha256")
echo 'PASS: unified platform regression'
