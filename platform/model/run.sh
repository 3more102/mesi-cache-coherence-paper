#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${CXX:-g++}" -std=c++17 -O3 -Wall -Wextra -Werror sweep.cpp -o "$tmp/sweep"
"$tmp/sweep" baseline | diff -u "${BASELINE_CSV:-../../reproduction/results/pure_false_sharing.csv}" -
echo 'PASS 12 warm baseline rows'
"$tmp/sweep" > "$tmp/results.csv"
diff -q results.csv "$tmp/results.csv"
python3 -E analyze.py "$tmp/results.csv" > "$tmp/paired.csv"
diff -q paired.csv "$tmp/paired.csv"
