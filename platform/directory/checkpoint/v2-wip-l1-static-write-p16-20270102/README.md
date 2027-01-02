# P16 static per-set L1 write-decode candidate

This isolated timing experiment starts from
`experiment/p16-line-bit2-predecode-20270101`, which preserves the completed
line-bit2 predecode route and its negative timing result. It changes only
`platform/directory/checkpoint/v2-wip/dir_l1.sv`.

## Change

The final predecode route's measured path starts at
`g_core[10].l1.out_line[3]` and ends at `g_core[7].l1.cache[0][6]`. Netlist
inspection traced the endpoint through the L1 cache write-enable mux. In the
RTL, that write used a dynamic `wset = fill ? aset : rset` plus a shared
`fill ? filled : req_data` data mux. This candidate expands writes into static
per-set/per-word branches: fills write `aset`, while a local store writes
`rset/rword` only when `fill` is false. This preserves fill priority and
removes the dynamic set and shared data selection from that write path.

The change is a timing hypothesis, not a proven improvement. One matched P16
route has been launched with output directed to
`/mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-staticwrite-rerun-20270102/`.
Do not restart or duplicate this attempt. No area, delay, power, or DRC result
is claimed until the wrapper exits successfully. The latest immutable
checkpoint is
`progress-snapshot-drt-opt1-90pct-20270102/`; detailed-route optimization
iteration 1 was at 90%, with 9,044 intermediate violations. The earlier
iteration-0 90% and iteration-1 10%/30%/70% snapshots remain preserved. None
of these counts is final DRC.

## Validation completed

- `JOBS=4 bash verify.sh | diff -u verify.txt -` — exit 0; canonical 207-case
  output matched byte-for-byte.
- `python3 sessions_mutants.py` — exit 0; RAM=0/1 controls passed and both
  injected session faults were rejected in both modes.
- `python3 mutants.py` — exit 0; all 35 data/policy mutations were detected.
- `python3 formal/progress_mutants.py` — exit 0; all 10 progress mutations
  were detected. This is mutation coverage, not a liveness proof.

## Next physical check

After confirming no OpenROAD process is active and the output path does not
exist, run exactly once:

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out /mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-staticwrite-rerun-20270102 \
  --jobs 1 --threads 1 --ports 16 --period 1.2 --util 55 \
  --core-only --only directory_session_p16
```

Compare final setup/hold slack, critical path, detailed-route violations,
area, wire, and vectorless power against both
`reproduced-route-20270101` and the completed
`line-bit2-predecode-rerun-20270102` archive. A zero DRT count is not
foundry DRC or LVS signoff.
