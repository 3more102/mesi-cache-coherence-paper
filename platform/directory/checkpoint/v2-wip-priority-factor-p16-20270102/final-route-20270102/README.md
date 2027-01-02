# P16 priority-factor final route archive

## Result

The matched P16 run completed with wrapper exit status 0. OpenROAD's final detailed-route pass reported **0 violations**. The `drc.rpt` file is empty; this is an OpenROAD routing result, not foundry DRC, LVS, or signoff.

| Metric | Final result |
|---|---:|
| Target period | 1.200 ns |
| Setup WNS | -0.837983 ns |
| Hold WNS | +0.023898 ns |
| Critical path | `g_core[0].l1.out_line[2]` → `g_core[6].l1.out_type[0]` |
| Data arrival / required | 2.1958 / 1.3578 ns |
| Slack-adjusted period | 2.037983 ns (derived) |
| Achievable frequency | 490.681 MHz (derived from WNS) |
| Cell area / reported utilization | 53,326 µm² / 66% |
| Total routed wire | 873,416 µm |
| Vias | 315,997 |
| Dynamic / leakage / total power | 44.77230 / 1.23467 / 46.00697 mW (vectorless estimate) |

The 1.2 ns target is missed by 837.983 ps. The 2.038 ns period and 490.681 MHz figure are arithmetic estimates from this one-corner setup WNS, not signoff frequency. The path starts at the registered L1 output line bit of core 0 and ends at the registered output-type bit of core 6. The mapped timing path is in `route.log`; endpoint register mapping is retained in `final.v`.

## Comparison with the completed direct-line-match P16 route

The direct-line-match reference reported setup/hold WNS -0.667655/+0.045698 ns, area 53,025 µm², wire 811,777 µm, 302,612 vias, vectorless total power 45.27736 mW, and 0 final detailed-route violations. Relative to it, this candidate has setup 170.328 ps worse and hold 21.800 ps worse; area rises 301 µm², wire 61,639 µm, vias 13,385, and total vectorless power 0.72961 mW. Both reported zero final detailed-route violations, but the priority-factor variant does not improve timing or meet target.

The route log contains changing intermediate violation counts across optimization iterations. Only the final detailed-route count of zero is reported here as the final OpenROAD route result. All incremental route-log snapshots are separately labeled intermediate on the candidate branch.

## Reproduction and files

`run.command` records the original invocation; use a fresh output path for a rerun, not the preserved `/mesi/.../priority-factor-rerun-20270102` path. `source-lock.json` records the RTL/script hashes, source commit, parameters, and tool version. `exit.status` records wrapper status 0. `SHA256SUMS` covers every file in this archive.

The archive includes final DEF, SPEF, routed and synthesized Verilog, detailed-route guide/log, synthesis log, and the empty DRC report. SPEF is extracted parasitics for this run; power remains a vectorless estimate.
