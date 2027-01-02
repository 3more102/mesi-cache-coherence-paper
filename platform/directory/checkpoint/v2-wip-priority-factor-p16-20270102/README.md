# P16 rider-priority factoring checkpoint (WIP)

The isolated candidate branch is
[`experiment/p16-rider-priority-factor-20270102`](https://github.com/3more102/mesi-cache-coherence-paper/tree/experiment/p16-rider-priority-factor-20270102).
The RTL source commit is `a3a0aefc8b795f536207f3ac6251870a32ac179e`; the
validation record and current route state are preserved on that branch.

The byte-identical 207-case replay, session/data/policy mutation suites,
10/10 bounded-progress mutations, and 524,280 selector-equivalence cases
across widths 1–16 passed. One matched P16 physical-flow job is active at
`/mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/priority-factor-rerun-20270102/`.
At latest inspection, detailed-route optimization iteration 0 had reached
100% with 11,352 intermediate violations, then iteration 1 reached 60% with
11,016 intermediate violations (down from 13,190 at 40%). These are progress
counts, not final DRC.
There is no final timing, area, power, or routing result. Checksummed log
snapshots preserve the transition and earlier progress. Do not restart or
duplicate the run.

The isolated README has the exact command and parameters. The final route,
if completed, must be archived separately and compared against the completed
direct-line-match parent; intermediate violations are not final DRC.
