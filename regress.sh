#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export LC_ALL=C PYTHONDONTWRITEBYTECODE=1
for suite in reproduce.sh reproduce_protocol.sh reproduce_cycle_ledger.sh reproduce_exhaustive.sh; do
  bash "$suite"
done
python3 reproduction/pacing/run_jitter.py
python3 platform/checks/coverage.py | sed '/\$finish called/d' | diff -u platform/checks/coverage.txt -
echo "MATCH transitions and additional controls"
