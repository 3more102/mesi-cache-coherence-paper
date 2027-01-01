#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")/reproduction"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
python3 eight_port/run.py "$tmp/evidence" --jobs "${MESI_JOBS:-1}" | diff -u eight_port/outcomes.txt -
echo 'MATCH eight-port native scoreboard, cycle ledger, and four negative controls'
