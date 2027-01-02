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

The physical route is launched separately only after these checks pass.

If validation passes, run one matched P16 core-only route with the same
Nangate45 setup (1.2 ns, 55% requested utilization, one job and thread). Save
the result under
`/mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/priority-factor-rerun-20270102/`.
Do not treat intermediate routing counts as final DRC.
