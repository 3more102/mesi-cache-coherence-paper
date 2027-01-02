# Final matched P16 bank-local tag-match route

This archive contains the single matched `directory_session_p16` run from
source commit `64925bd8f5b4e4f25f210401e0a13778d882679b` on
`experiment/p16-bank-local-tag-match-20270102`. The wrapper exited 0. The
final OpenROAD detailed-route summary reports zero violations. The included
`drc.rpt` is empty; this one-corner Nangate45 run is not foundry DRC, LVS, or
signoff.

## Final metrics

| Metric | Result |
|---|---:|
| Target period | 1.200000 ns |
| Setup WNS | -0.664733 ns |
| Hold WNS | +0.038775 ns |
| Slack-adjusted period | 1.864733 ns |
| Derived frequency | 536.27 MHz |
| Area | 53,519 µm² |
| Reported utilization | 66% |
| Routed wire | 832,559 µm |
| Vias | 309,012 |
| Vectorless dynamic power | 44.466860 mW |
| Vectorless leakage power | 1.241731 mW |
| Vectorless total power | 45.708590 mW |
| Final detailed-route violations | 0 |

The measured critical path is
`g_core[1].l1.out_line[2]` → `g_bank[0].bank.mem[3][14]`, with 2.0536 ns
arrival, 1.3889 ns required time, and -0.6647 ns slack. The mapped path
compares the request line against the bank's active line before traversing
eligibility and bank write-selection logic. This candidate misses the 1.2 ns
target by 664.733 ps; it is not timing closure.

## Comparison

| Candidate | Setup WNS | Hold WNS | Area | Wire | Vias | Total power |
|---|---:|---:|---:|---:|---:|---:|
| Bank-local tag match | -664.733 ps | +38.775 ps | 53,519 µm² | 832,559 µm | 309,012 | 45.708590 mW |
| Priority-factor parent | -837.983 ps | +23.898 ps | 53,326 µm² | 873,416 µm | 315,997 | 46.006970 mW |
| Direct-line-match parent | -667.655 ps | +45.698 ps | 53,025 µm² | 811,777 µm | 302,612 | 45.277360 mW |

Relative to priority-factor, setup WNS improves by 173.250 ps, while area
increases by 193 µm²; wire, vias, and vectorless total power decrease by
40,857 µm, 6,985, and 0.298380 mW. Relative to direct-line-match, setup
improves by only 2.922 ps, while hold slack falls by 6.923 ps, area rises by
494 µm², wire rises by 20,782 µm, vias rise by 6,400, and total power rises
by 0.431230 mW.

The route log retains intermediate nonzero violation counts from earlier
iterations. Only the final detailed-route summary is reported above.

## Reproduction and contents

`run.command` records the exact matched invocation. `source-lock.json` records
source hashes, tool version, parameters, and final metrics. `summary.csv`
contains the parsed final metrics. `SHA256SUMS` covers all archive files
except itself.

The archive includes `final.def`, `final.spef`, `final.v`, `net.v`,
`route.guide`, `route.log`, `synth.log`, `drc.rpt`, the run command, source
lock, summary, and wrapper exit status. No GDS or foundry signoff report was
produced.
