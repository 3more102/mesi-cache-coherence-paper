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
| `../v2-session128-balanced-max/p2-z3/` | P2, one bank, minimal geometry, with exact balanced peer-wait maximum | Pass, base case and induction in 11 s; rank property and RTL unchanged |
| `../v2-session128-balanced-max/p4-yices-defaults/` | P4, two banks, default datapath, with exact balanced peer-wait maximum | Pass, base case and induction in 70 s; rank property and RTL unchanged |

None of the timeouts produced a counterexample. The P4 Yices configuration
uses the default larger datapath and timing parameters; it is not the same
parameterization as the minimal P4 Z3/PDR attempts.

The balanced-maximum P2 pass uses the proof-only option
`--progress-balanced-peer-max`. It changes the procedural peer-maximum
reduction into an equivalent balanced comparator tree. It does not alter RTL,
assumptions, response-bound arithmetic, or assertions. Its complete generated
input and solver output are archived in
`v2-session128-balanced-max/p2-z3/`; the adjacent README records source hashes
and the exact command. Applying the same exact reduction proves P4 with Yices
at the default two-bank geometry in 70 seconds; its input and logs are archived
beside the P2 run. These proofs establish only their fixed configurations and
do not prove P8 or larger. A separate P8 Yices attempt using the same balanced
reduction passed its base case but timed out during induction at 300 seconds
without a counterexample; it is archived in
`v2-session128-balanced-max/p8-yices-timeout/`.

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
