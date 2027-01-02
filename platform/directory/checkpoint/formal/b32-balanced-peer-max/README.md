# Balanced peer-wait maximum proof checkpoint

The original liveness instrumentation reduces each contender's wait values
with a serial `for` loop. `--progress-balanced-peer-max` emits the same
maximum as a balanced binary tree, padding non-power-of-two port counts with
zero-valued leaves. The rider-count reduction is unchanged. This is a
proof-structure rewrite only: it changes no RTL, environment assumption, rank
formula, or assertion.

## Results

| Ports | Solver | Limit | Result |
| ---: | --- | ---: | --- |
| 2 | Z3 | 60 s | PASS, about 3 s |
| 4 | Z3 | 60 s | PASS, about 24 s |
| 8 | Yices | 120 s | PASS, 19 s |
| 16 | Yices | 180 s | PASS, 143 s |
| 8 | Z3 | 120 s | Base case PASS; induction timed out, no counterexample |
| 32 | Yices | 300 s | Base case PASS; induction timed out without a counterexample |

The P2/P4/P8/P16 runs prove the unchanged bounded-rank assertions for those
configurations. Smaller-core results do not imply P32. The P32 attempt's
generated input and logs are in `p32-yices-timeout/`; it must finish with both
base and induction PASS before it can be reported as proven.

A separate V2 WIP P32 attempt used the same balanced peer-max decomposition
with `SESSION=128`, `LINGER=24`, and ABC-PDR. It timed out at 300 seconds in
frame 8 without a proof or counterexample. Its exact input and logs are
preserved in `../v2-rider-select-p32-abcpdr/`; this result does not prove V2
P32 liveness.

A second V2 WIP P32 attempt used Yices with the same decomposition and
`SESSION=128`, `LINGER=24`. Its depth-2 base case passed, but induction timed
out at 300 seconds without a proof or counterexample. The exact SMT2 input and
logs are preserved in `../v2-rider-select-p32-yices/`; this result also does
not prove V2 P32 liveness.

A third V2 WIP P32 attempt used Z3 with the same decomposition and parameters.
Its depth-2 base case passed, but induction timed out at 300 seconds without a
proof or counterexample. The exact SMT2 input and logs are preserved in
`../v2-rider-select-p32-z3-attempt-2-20270101/`; this result also does not
prove V2 P32 liveness.

## Reproduction

From the repository root, run `platform/directory/formal/run.py` with
`--progress --progress-balanced-peer-max`, `--BANKS 1 --SETS 1
--LINE_WORDS 1 --AW 1 --DW 1`, the `--PORTS` value above, and the solver and
timeout shown in the table. Other parameters use the runner defaults.
`job.sby`, the generated `design.sv`, and both SBY logs are preserved for each
completed pilot. Large intermediate SMT/Yosys caches are intentionally
excluded.

The P32 command is:

```sh
python3 platform/directory/formal/run.py \
  --out /tmp/progress-balanced-max-p32-yices --timeout 300 \
  --progress --progress-balanced-peer-max --solver yices \
  --PORTS 32 --BANKS 1 --SETS 1 --LINE_WORDS 1 --AW 1 --DW 1
```

## Source identity

The runs used the worktree based on commit `68caa8e`. The runner and proof
property hashes were:

```text
c93727c8eb7f020b4fc5a1d6b01b744fbe4b124eb418f83e8a935c9511c41794  platform/directory/formal/run.py
7a19e300d01c97015dc017b47d46303f2f9fca2d5393786995a73a22a487cd2a  platform/directory/formal/progress.svh
f91383700f65ec2b4b49f1320580e7d2d6caa425254d628d34dbcc788edc9bac  platform/directory/dir_l1.sv
62329838016b0b47d08d3c45a57a81be63b8516b5039ee6d595f70b030eaab29  platform/directory/dir_bank.sv
cc8376339af81c05dbb119ad061ff96cfb0b57778c12144117e31c29976283d5  platform/directory/mesi_directory.sv
```
