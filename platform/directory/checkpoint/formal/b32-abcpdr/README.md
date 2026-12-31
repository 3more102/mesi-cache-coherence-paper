# V1 32-core response-bound ABC-PDR attempt

This run targets the V1 progress property with `PORTS=32`, `BANKS=1`,
`LINE_WORDS=1`, `SETS=1`, `AW=1`, `DW=1`, `HOP=1`, `MEM_CYCLES=0`,
`RIDE=3`, and sessions disabled. ABC-PDR passed the depth-2 base case, then
timed out at 300 seconds while proving progress. It reached frame 9 and
produced no counterexample or proof status. This is inconclusive, not a pass.

```bash
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v1-b32-abc-pdr --timeout 300 --progress --engine abc-pdr \
  --PORTS 32 --BANKS 1 --LINE_WORDS 1 --SETS 1 --AW 1 --DW 1 \
  --HOP 1 --MEM_CYCLES 0
```

`design.sv`, `job.sby`, and `sby.log` preserve the generated input and full
output. The earlier long Yices attempt is preserved at
`checkpoint/formal/b32.log`.
