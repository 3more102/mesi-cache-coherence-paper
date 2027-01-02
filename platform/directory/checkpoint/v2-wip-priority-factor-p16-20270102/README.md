# P16 rider-priority factoring experiment (WIP)

This isolated experiment starts from direct-line-match branch commit
`4b67ef2a4b7932b97287a7765526092f4a884069`. The measured parent route ends at
`g_bank[0].bank.line[2]` → `req_ready[1]` and misses the 1.2 ns target.

The original `pick` selects the lowest set bit after choosing between the
stored rider set and current eligible requests. This candidate computes the
lowest eligible bit and lowest stored-rider bit separately, then applies the
`closed`/open-session mux afterward. It preserves lowest-index service while
moving that state mux off the line-match-to-grant priority reduction. It
changes no state, request ordering, or protocol latency.

Validation passed before routing:

- The selector-equivalence check covered 524,280 state/mask cases for widths
  1–16.
- `JOBS=4 bash verify.sh | diff -u verify.txt -` matched the canonical replay
  byte-for-byte.
- `python3 mutants.py` passed the directed session and data/policy mutation
  suites.
- `python3 formal/progress_mutants.py` detected all 10 progress mutations.

The single matched P16 physical-flow job remains active. Optimization
iteration 2 reached 100% with 6,167 intermediate violations; iteration 3 is
at 40% with 4,629. This is not final DRC. No final timing, area, power, or
routing result is available. Do not restart or duplicate this run.

Exact command:

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk --openroad /opt/or/usr/bin/openroad \
  --out /mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/priority-factor-rerun-20270102 \
  --jobs 1 --threads 1 --ports 16 --period 1.2 --util 55 \
  --core-only --only directory_session_p16
```

The persistent output is under
`/mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/priority-factor-rerun-20270102/`.
The checksummed
[`progress-snapshot-placement-20270102/`](progress-snapshot-placement-20270102/)
preserves the synthesized netlist, synthesis log, and route-log prefix from
the pre-DRT placement/resizing phase. The checksummed
[`progress-snapshot-drt-iteration0-30pct-20270102/`](progress-snapshot-drt-iteration0-30pct-20270102/)
preserves the route guide and detailed-route log prefix at 30% progress.
The checksummed
[`progress-snapshot-drt-iteration0-60pct-20270102/`](progress-snapshot-drt-iteration0-60pct-20270102/)
preserves a later route-log prefix at 60%. The checksummed
[`progress-snapshot-drt-iteration0-80pct-20270102/`](progress-snapshot-drt-iteration0-80pct-20270102/)
preserves the 80% route-log prefix. The checksummed
[`progress-snapshot-drt-iteration1-10pct-20270102/`](progress-snapshot-drt-iteration1-10pct-20270102/)
preserves the iteration transition and 10% progress. The checksummed
[`progress-snapshot-drt-iteration1-40pct-20270102/`](progress-snapshot-drt-iteration1-40pct-20270102/)
preserves the 40% route-log prefix. The checksummed
[`progress-snapshot-drt-iteration1-60pct-20270102/`](progress-snapshot-drt-iteration1-60pct-20270102/)
preserves the subsequent 60% route-log prefix. The checksummed
[`progress-snapshot-drt-iteration3-30pct-20270102/`](progress-snapshot-drt-iteration3-30pct-20270102/)
preserves iteration 3 through 30% progress. All are intermediate only; do
not treat progress counts as final DRC.
