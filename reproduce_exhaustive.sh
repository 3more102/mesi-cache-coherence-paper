#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")/reproduction"
bash run_exhaustive_replay.sh | diff -u results/exhaustive_replay.log -
echo 'MATCH exhaustive finite transaction replay'
