# V2 session-enabled response-bound proof attempts

The property is end-to-end progress with `SESSION=128`, `LINGER=24`, and
`RIDE=3`. RAM mode and geometry are listed per attempt. A pass is an induction
proof; a timeout is inconclusive. Each directory preserves generated
`design.sv`, `job.sby`, and the complete `sby.log` for its attempt.

| Directory | Configuration | Result |
|---|---|---|
| `p2-z3/` | P2, one bank, one word/line, `HOP=1`, `MEM_CYCLES=0` | Pass, base case and induction |
| `../v2-session128-p2-ram1/` | P2, one bank, default two-word line geometry, `RAM=1` | Pass with Z3, base case and induction in 18 s |
| `p4-yices-defaults/` | P4, two banks, two words/line, `HOP=2`, `MEM_CYCLES=8` | Base case pass; induction timed out at 200 s |
| `p4-z3/` | P4, two banks, one word/line, `HOP=1`, `MEM_CYCLES=0` | Base case pass; induction timed out at 300 s |
| `p4-abcpdr/` | Same minimal P4 geometry as `p4-z3/` | ABC-PDR timed out at 300 s, after frame 37 |

None of the timeouts produced a counterexample. The P4 Yices configuration
uses the default larger datapath and timing parameters; it is not the same
parameterization as the minimal P4 Z3/PDR attempts.

Reproduction commands from the repository root:

```bash
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-session128-p2-z3 --timeout 300 --progress --solver z3 \
  --PORTS 2 --BANKS 1 --LINE_WORDS 1 --SETS 1 --AW 1 --DW 1 \
  --HOP 1 --MEM_CYCLES 0 --SESSION 128 --LINGER 24 --RIDE 3 --RAM 0

python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-session128-p2-ram1 --timeout 300 --progress --solver z3 \
  --PORTS 2 --BANKS 1 --SESSION 128 --LINGER 24 --RAM 1

python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-session128-p4-z3 --timeout 300 --progress --solver z3 \
  --PORTS 4 --BANKS 2 --LINE_WORDS 1 --SETS 1 --AW 2 --DW 1 \
  --HOP 1 --MEM_CYCLES 0 --SESSION 128 --LINGER 24 --RIDE 3 --RAM 0

python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-session128-p4-abcpdr --timeout 300 --progress \
  --engine abc-pdr --PORTS 4 --BANKS 2 --LINE_WORDS 1 --SETS 1 \
  --AW 2 --DW 1 --HOP 1 --MEM_CYCLES 0 \
  --SESSION 128 --LINGER 24 --RIDE 3 --RAM 0
```
