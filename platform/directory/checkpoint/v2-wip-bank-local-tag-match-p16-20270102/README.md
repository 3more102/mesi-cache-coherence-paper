# P16 bank-local tag-match optimization (WIP)

This isolated candidate starts from the measured priority-factor route on
`experiment/p16-rider-priority-factor-20270102`. That parent completed with
zero final OpenROAD detailed-route violations but missed the 1.2 ns target by
837.983 ps. Its critical path starts at
`g_core[0].l1.out_line[2]` and ends at `g_core[6].l1.out_type[0]`.

## Change

In `dir_bank.sv`, power-of-two bank configurations compare only the line-tag
bits above the bank-index bits. `mesi_directory.sv` already filters each
bank's `rq_valid` by `oline % BANKS == bank`; therefore every valid request
and the active transaction have the same low `log2(BANKS)` line bits. The
match for those requests is equivalent, while the equality reduction is
narrower. BANKS=1 and non-power-of-two values retain the full-line compare.
No state, ordering, or cycle is added.

## Validation

- `JOBS=4 bash verify.sh | diff -u verify.txt -` passed the canonical replay
  matrix, including 16- and 32-core cases with power-of-two bank counts.
- `python3 mutants.py` detected all 35 session/data/policy mutations.
- `python3 formal/progress_mutants.py` detected all 10 progress mutations.
- A P4/BANKS4 Yices end-to-end progress proof passed with
  `SESSION=4/LINGER=2/RIDE=3`.
- A finite checker exhaustively compared the reduced and full equality
  predicates for all 32-by-32 line pairs at BANKS=1,2,4,8.

A separate ad hoc BANKS=3 simulation is not a supported configuration in the
existing model: its `2^LA / BANKS` directory sizing truncates, and the
simulation reached an out-of-range-backed stale load. The change takes the
full-comparison fallback for non-power-of-two banks; no BANKS=3 result is
claimed.

## Physical route

The single matched P16 job has started, using the 1.2 ns target, 55%
utilization, four banks, and one OpenROAD thread. At latest inspection, its
OpenROAD process was active in the physical-design flow and `route.log` was
being written. Timing in this log is intermediate, not final. Do not restart
or duplicate it. No final route metrics or DRC result exists yet. The persistent output is
`/mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/bank-local-tag-match-rerun-20270102/`.
The exact invocation is in `run.command`; hashes and tool version are in
`source-lock.json`. Its result must be compared against the archived
priority-factor parent. Intermediate routing counts are not final DRC.
