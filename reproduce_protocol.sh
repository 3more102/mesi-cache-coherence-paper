#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")/reproduction"
bash run_protocol_scoreboard.sh | diff -u results/protocol_scoreboard.log -
echo 'MATCH protocol_scoreboard (24 configurations/seeds)'
python3 run_protocol_mutants.py | diff -u results/protocol_mutants.log -
echo 'MATCH protocol_mutants (6 intended negative controls)'
