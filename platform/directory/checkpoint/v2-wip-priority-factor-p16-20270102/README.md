# P16 rider-priority factoring checkpoint (WIP)

The isolated candidate branch is
[`experiment/p16-rider-priority-factor-20270102`](https://github.com/3more102/mesi-cache-coherence-paper/tree/experiment/p16-rider-priority-factor-20270102).
The RTL source commit is `a3a0aefc8b795f536207f3ac6251870a32ac179e`; the
validation record and current route state are preserved on that branch.

The byte-identical 207-case replay, session/data/policy mutation suites,
10/10 bounded-progress mutations, and 524,280 selector-equivalence cases
across widths 1–16 passed. One matched P16 physical-flow job is active at
`/mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/priority-factor-rerun-20270102/`.
At latest inspection, OpenROAD was in detailed-route optimization iteration
0 at 70%, reporting 5,871 intermediate violations. This is not final DRC;
there is no final timing, area, power, or routing result. Checksummed
guide/log snapshots at 30% and 60% are on the candidate branch. Do not
restart or duplicate the run.

The isolated README has the exact command and parameters. The final route,
if completed, must be archived separately and compared against the completed
direct-line-match parent; intermediate violations are not final DRC.
