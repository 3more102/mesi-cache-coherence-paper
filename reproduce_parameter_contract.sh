#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname "$0")/reproduction"
bash run_parameter_contract.sh | diff -u results/parameter_contract_8port.log -
printf 'MATCH expanded 2/4/8-port parameter contract\n'
