#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")/reproduction"
bash run_parameter_contract.sh | diff -u results/parameter_contract.log -
printf 'MATCH parameter contract\n'
