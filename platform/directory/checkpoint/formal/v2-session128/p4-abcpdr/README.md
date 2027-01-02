# V2 session response-bound proof attempt: P4 ABC-PDR

The proof passed its base case, then the ABC-PDR engine timed out after the
300-second limit while proving progress. It reached frame 37, produced no
counterexample, and returned no proof status. Treat this as **inconclusive**,
not a pass or a failure of the property.

Configuration: `PORTS=4`, `BANKS=2`, `LINE_WORDS=1`, `SETS=1`, `AW=2`,
`DW=1`, `HOP=1`, `MEM_CYCLES=0`, `RIDE=3`, `SESSION=128`, `LINGER=24`,
`RAM=0`, no mutant.

Command, run from the repository root:

```bash
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-session128-p4-abcpdr --timeout 300 --progress \
  --engine abc-pdr --PORTS 4 --BANKS 2 --LINE_WORDS 1 --SETS 1 \
  --AW 2 --DW 1 --HOP 1 --MEM_CYCLES 0 \
  --SESSION 128 --LINGER 24 --RIDE 3 --RAM 0
```

`design.sv` and `job.sby` preserve the generated proof input. `sby.log`
preserves the complete tool output.
