#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")/reproduction"
bash run_cycle_ledger.sh | diff -u results/cycle_ledger.log -
echo 'MATCH external cycle ledger and native fairness controls'
