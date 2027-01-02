# P16 rider-priority factoring route checkpoint

The isolated candidate branch is
[`experiment/p16-rider-priority-factor-20270102`](https://github.com/3more102/mesi-cache-coherence-paper/tree/experiment/p16-rider-priority-factor-20270102).
The RTL source commit is `a3a0aefc8b795f536207f3ac6251870a32ac179e`.
The final DEF/SPEF, routed and synthesized netlists, route guide/logs,
synthesis log, source lock, summary, run command, exit status, and SHA-256
manifest are in the
[final-route archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-rider-priority-factor-20270102/platform/directory/checkpoint/v2-wip-priority-factor-p16-20270102/final-route-20270102/README.md).

The byte-identical 207-case replay, session/data/policy mutation suites,
10/10 bounded-progress mutations, and 524,280 selector-equivalence cases
across widths 1–16 passed. The matched P16 flow completed with wrapper exit 0
and zero final OpenROAD detailed-route violations. Setup/hold WNS are
-0.837983/+0.023898 ns; area is 53,326 µm², routed wire 873,416 µm, vias
315,997, and vectorless total power 46.00697 mW. Its critical path is
`g_core[0].l1.out_line[2]` → `g_core[6].l1.out_type[0]`; it misses 1.2 ns by
837.983 ps and setup is 170.328 ps worse than direct-line-match. The
slack-adjusted period is 2.037983 ns (490.681 MHz derived).

The empty `drc.rpt` is not foundry DRC, LVS, or signoff. Checksummed route-log
snapshots remain available on the isolated candidate branch and are
intermediate only.
