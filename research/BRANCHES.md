# Branch map, 2026-12-31

The history is one line with one join and one side commit. Counts are commits
ahead of `main`, which none of these branches changes.

```
main 44ccf75
├─ review/paced-mesi-arrivals (4, draft PR 1) ───────────────────┐
└─ review/concurrent-protocol-scoreboard-20261231 (1)            │
   └─ review/bounded-exhaustive-transaction-replay-20261231 (2)  │
      └─ review/external-cycle-ledger-fairness-20261231 (3) ─────┤
                                                              merge dbca247
review/integrated-verification-v1 (9) ◄──────────────────────────┘
└─ research/false-sharing-detector (10)
   └─ research/protocol-comparison (11)
      └─ research/scalable-mesi-8port (12)
         └─ research/formal-mesi-properties (13)
            ├─ review/platform-regression-gate-20261231 (14)
            └─ research/adaptive-false-sharing (14)
               └─ research/fpga-implementation (15)
                  └─ review/physical-regression-integration-20261231 (24)
                     └─ research/directory-coherence-20261231
```

`review/physical-regression-integration-20261231` contains every other branch
except the one commit on `review/platform-regression-gate-20261231`. Both add
`platform/regress_all.sh`. The integrated version covers the same suites and
adds the physical replay. The side version also checks for missing tools up
front, which is the only part worth carrying over.
