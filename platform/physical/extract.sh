#!/usr/bin/env bash
set -euo pipefail
for d in direct two monitor off on; do
  echo "=== $d ==="
  grep -E 'Number of cells:|DFF_X1 +[0-9]+$|Chip area for module' "$1/$d/area.log" | tail -3
  sed -n '/^Startpoint:/,$p' "$1/$d/timing.log" | sed 's/ *$//'
  grep -E '^ +SB_(DFF[^ ]*|LUT4) +[0-9]+$' "$1/$d/ice.log"
  grep -E 'ICESTORM_(LC|RAM):|Max frequency for clock|Program finished' "$1/$d/route.log"
done
