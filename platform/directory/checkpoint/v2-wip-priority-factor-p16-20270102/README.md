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

An exhaustive selector-equivalence check passed 524,280 state/mask cases for
widths 1–16. The byte-identical replay, mutation suites, and bounded-progress
mutation checks are running; update this checkpoint with their final status
before claiming validation. No physical route has started yet.

If validation passes, run one matched P16 core-only route with the same
Nangate45 setup (1.2 ns, 55% requested utilization, one job and thread). Save
the result under
`/mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/priority-factor-rerun-20270102/`.
Do not treat intermediate routing counts as final DRC.
