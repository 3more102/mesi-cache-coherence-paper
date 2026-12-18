#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")/reproduction"
check() {
    local script="$1" expected="$2"
    bash "$script" | diff -u "$expected" -
    printf 'MATCH %s\n' "$script"
}
check baseline/run.sh baseline/results/measurements.csv
check baseline/run_bursts.sh baseline/results/burst_sweep.csv
check baseline/run_contention.sh baseline/results/contention.csv
check baseline/run_tag_trace.sh baseline/results/tag_trace.csv
check run_baseline_equivalence.sh results/equivalence.log
check run_scale.sh results/scaling.csv
check run_independent.sh results/independent.log
check run_negative_controls.sh results/negative_controls.log
check run_pure_false_sharing.sh results/pure_false_sharing.csv
check run_independent_wide.sh results/wide_independent.log

python3 pacing/run.py
