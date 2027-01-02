# P16 bank-local line-tag candidate (WIP)

The isolated candidate branch is
[`experiment/p16-bank-local-tag-match-20270102`](https://github.com/3more102/mesi-cache-coherence-paper/tree/experiment/p16-bank-local-tag-match-20270102).
It narrows the `dir_bank` line comparator for power-of-two banks using the
existing top-level filter that only asserts `rq_valid` for requests mapped to
that bank. BANKS=1 and non-power-of-two configurations retain a full-line
compare.

The canonical replay, all 35 session/data/policy mutations, all 10 progress
mutations, and a P4/BANKS4 Yices progress proof passed before routing. One
matched P16 physical-flow job has started with the same 1.2 ns target and 55%
utilization as the measured priority-factor parent. OpenROAD is active and
`route.log` is being written. Any current timing entries are intermediate;
there are no final route metrics or DRC results yet. Do not restart or
duplicate it.

The exact command, source hashes, and tool version are recorded on the
isolated branch. The persistent output is
`/mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/bank-local-tag-match-rerun-20270102/`.
