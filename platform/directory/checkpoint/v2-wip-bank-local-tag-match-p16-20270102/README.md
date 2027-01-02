# P16 bank-local line-tag candidate (measured; timing target missed)

The isolated candidate branch is
[`experiment/p16-bank-local-tag-match-20270102`](https://github.com/3more102/mesi-cache-coherence-paper/tree/experiment/p16-bank-local-tag-match-20270102).
It narrows the `dir_bank` line comparator for power-of-two banks using the
existing top-level filter that only asserts `rq_valid` for requests mapped to
that bank. BANKS=1 and non-power-of-two configurations retain a full-line
compare.

The canonical replay, all 35 session/data/policy mutations, all 10 progress
mutations, a P4/BANKS4 Yices progress proof, and exhaustive comparator
equivalence checks passed before routing. The matched P16 run used the same
1.2 ns target and 55% utilization as the measured priority-factor parent.

The route wrapper exited 0, and the final detailed-route summary reports zero
violations. Setup/hold WNS are -0.664733/+0.038775 ns, area is 53,519 µm²,
routed wire is 832,559 µm, vias are 309,012, and vectorless total power is
45.708590 mW. The measured path is
`g_core[1].l1.out_line[2]` → `g_bank[0].bank.mem[3][14]`; it misses 1.2 ns by
664.733 ps. Setup improves 173.250 ps over priority-factor, but only 2.922 ps
over direct-line-match; neither comparison indicates timing closure.

The [final route archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-bank-local-tag-match-20270102/platform/directory/checkpoint/v2-wip-bank-local-tag-match-p16-20270102/final-route-20270102/README.md)
contains final DEF/SPEF/netlists, route guide/logs, source lock, summary,
wrapper status, and SHA-256 manifest. The empty DRC report is not foundry DRC,
LVS, or signoff. The source branch also documents the unsupported BANKS=3
probe and the exact reproduction command.
