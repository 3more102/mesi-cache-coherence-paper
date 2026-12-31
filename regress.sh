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
bash platform/detector/run.sh
bash platform/rtl/regress.sh | diff -u platform/rtl/scalable.txt -
echo "MATCH 24 scalable RTL runs"
bash platform/model/run.sh
bash platform/rtl/protocol_semantics.sh
bash platform/rtl/adaptive.sh | diff -u platform/rtl/adaptive.txt -
echo "MATCH adaptive migration and reset controls"
bash platform/directory/verify.sh | diff -u platform/directory/verify.txt -
python3 platform/directory/mutants.py | diff -u platform/directory/mutants.txt -
echo "MATCH 207 directory and parallel-snooper runs and 22 injected faults"
if [[ ${FORMAL:-0} == 1 ]]; then
  python3 platform/formal/run.py
  (cd platform/formal/build && sha256sum -c ../evidence/generated.sha256)
fi
