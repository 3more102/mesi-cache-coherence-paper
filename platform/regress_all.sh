#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C
# Require formal verification; never silently downgrade to simulation only.
FORMAL=1 bash regress.sh
(cd reproduction && sha256sum -c SHA256SUMS)
if (( $# > 1 )); then
    echo "Usage: bash platform/regress_all.sh [Nangate45-liberty]" >&2
    exit 2
fi
if (( $# == 1 )); then
    # Physical flow requires the pinned library and documented tools.
    bash platform/physical/run.sh "$1"
    python3 platform/physical/report.py build/physical | diff -u platform/physical/summary.csv -
    echo 'MATCH archived physical estimates'
else
    echo 'Physical replay NOT RUN: supply pinned Nangate45 Liberty path'
fi
echo 'PASS: simulation and formal regression'
