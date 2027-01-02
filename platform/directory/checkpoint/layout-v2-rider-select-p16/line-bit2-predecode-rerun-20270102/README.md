# P16 line-bit2 predecode route archive

The complete route archive is preserved on the isolated branch
[`experiment/p16-line-bit2-predecode-20270101`](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-line-bit2-predecode-20270101/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-predecode-rerun-20270102/README.md).
It includes the final DEF, SPEF, netlists, route guide, synthesis and route
logs, empty final DRC report, parsed summary, exit status, progress snapshots,
and SHA-256 manifests. This pointer avoids duplicating the large extracted
SPEF in the research branch.

Verified final results: route wrapper exit code 0; zero final detailed-route
violations; setup WNS −0.795885 ns; hold WNS +0.020135 ns; area 53,446 µm²;
66% reported utilization; 823,868 µm routed wire; 291,406 vias; and vectorless
total power 44.99471 mW. The derived slack-adjusted period is 1.995885 ns
(501.031 MHz), so the 1.2 ns target is missed by 795.885 ps. The final
critical path is `g_core[10].l1.out_line[3]` to
`g_core[7].l1.cache[0][6]`. These one-corner vectorless results are not
signoff.
