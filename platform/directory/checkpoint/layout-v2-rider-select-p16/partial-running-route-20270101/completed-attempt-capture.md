# Captured summary from a completed P16 route whose artifacts were lost

This is a transcription of the completed route's final `route.log` before the
sandbox removed its temporary output tree. The flow exited with code 0, but
`final.v`, `final.def`, `final.spef`, and the raw final log were gone before
they could be copied. This note preserves the captured measurements; it is not
a substitute for the raw artifact-backed reproduction in
`../reproduced-route-20270101/`.

The run used WIP RTL SHA-256
`7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b`, the
Nangate45 PDK, 16 ports, a 1.2 ns target, and 55% requested utilization.

| Captured metric | Value |
|---|---:|
| Setup WNS | -0.732391 ns |
| Hold WNS | +0.032115 ns |
| Setup-path data arrival | 1.6924 ns |
| Setup-path required time | 0.9600 ns |
| Design area | 53,432 µm² |
| Reported utilization | 66% |
| Sum of reported routed-metal wire lengths | 836,300 µm |
| Final detailed-route violations | 0 |
| Total vectorless power estimate | 44.99636 mW |
| Dynamic power estimate | 43.76898 mW |
| Leakage power estimate | 1.227375 mW |
| Total vias | 292,643 |

The worst setup path started at DFF `_53952_`, mapped to
`g_bank[3].bank.line[2]`, and ended at output `req_ready[1]`. The 1.6924 ns
arrival includes the routed launch clock path; the output constraint includes
0.2400 ns external delay. The slack-adjusted period is 1.932391 ns and the
corresponding 517.5 MHz figure is derived, not a signoff Fmax measurement.

The detailed-router iteration reports ended at 0 violations. `drc.rpt` was
empty. This flow did not run LVS or foundry DRC. Power used global vectorless
activity 0.1 and duty 0.5, not workload-derived activity.

The same-source reproduction is complete in `../reproduced-route-20270101/`.
It preserves the final netlist, DEF, SPEF, DRC file, route log, summary CSV,
and checksums. The reproduced timing, area, utilization, final DRT, power, and
via values match this capture. Its exact routed-wire total is 836,304 µm; this
note's earlier 836,300 µm value was rounded. Use the persistent reproduction
for publication citations and future comparisons.
