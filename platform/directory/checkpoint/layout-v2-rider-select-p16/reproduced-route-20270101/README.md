# Reproduced P16 rider-selector route

This run reproduces the matched WIP P16 route after the prior completed route's
temporary output directory was reaped before its final artifacts could be
copied. The prior process had exited successfully; the final report values
captured before cleanup are recorded separately in the parent experiment notes,
but its DEF, SPEF, and final netlist were unavailable afterward. Earlier
partial logs remain in `../partial-running-route-20270101/`.

The reproduced run uses the same WIP source hash
`7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b`,
Nangate45 PDK, OpenROAD `26Q4-5229-g4460b8d2ae`, 16 ports, 1.2 ns target,
55% requested utilization, core-only flow, one job, and one thread. Output is
written directly into this archive so it survives temporary-directory
cleanup.

## Final results

The route exited successfully (`exit_code=0`). Detailed routing ended at zero
violations; the intermediate per-iteration counts in `route.log` are not final
DRC results. The flow's empty `drc.rpt` and the final router report are
preserved. There is no LVS or foundry signoff in this flow.

| Metric | Result |
|---|---:|
| Target period | 1.200000 ns |
| Setup WNS | -0.732391 ns |
| Hold WNS | +0.032115 ns |
| Setup-path data arrival / required | 1.6924 / 0.9600 ns |
| Slack-adjusted period | 1.932391 ns |
| Derived frequency (`1000 / period`) | 517.5 MHz |
| Area | 53,432 µm² |
| Reported utilization (55% requested) | 66% |
| Routed wire length | 836,304 µm |
| Final detailed-route violations | 0 |
| Dynamic power (vectorless) | 43.76898 mW |
| Leakage power (vectorless) | 1.227375 mW |
| Total power (vectorless) | 44.99636 mW |
| Total vias | 292,643 |

The 1.2 ns target is missed by 0.732391 ns. The worst setup path is a
register-to-output path from `_53952_` (`g_bank[3].bank.line[2]` in `final.v`)
to `req_ready[1]`. Its 1.6924 ns arrival is checked against 0.9600 ns after
the 0.2400 ns output external delay. The worst hold path is from input
`req_addr[44]` to register `_55330_`, with +0.0321 ns slack. The complete
timing paths and final extraction records are in `directory_session_p16/route.log`;
there is no separate timing report file.

## Gate-level critical-path trace

The setup path's first data gate is XNOR2 `_31235_`: its `net12760` input is
buffered from `g_bank[3].bank.line[2]`, and its `net12486` input is buffered
from `g_core[14].l1.out_line[2]`. The path then passes through NAND3 `_31239_`,
NOR3 `_31240_`, and AOI22 `_31244_`, whose other input cone includes
`g_bank[3].bank.riders[14]`; it continues through the eligibility/rider and
ready-selection logic to `req_ready[1]`. The full routed path is in
`directory_session_p16/route.log` around lines 971–1008, and the mapped cells
are preserved in `directory_session_p16/final.v`.

This trace identifies the line-match/eligibility/rider cone as a measured
optimization target, rather than only the final grant mux. The isolated
grant-ready rewrite currently under route produced byte-identical synthesized
netlist and global-route guide hashes to this baseline, so it has not changed
the mapped logic. Its final physical result is still pending.

| P16 implementation | Setup WNS | Hold WNS | Area | Routed wire | Final DRT |
|---|---:|---:|---:|---:|---:|
| Prior RIDE/session | -0.7950 ns | +0.0399 ns | 51,419 µm² | 770,368 µm | 0 |
| Prior ready-factor | -0.8638 ns | +0.0176 ns | 51,766 µm² | 776,764 µm | 0 |
| This same-source reproduction | -0.7324 ns | +0.0321 ns | 53,432 µm² | 836,304 µm | 0 |

Compared with the prior RIDE/session implementation, setup slack improves
62.6 ps, hold slack decreases 7.8 ps, area increases 2,013 µm², and routed
wire increases 65,936 µm. Compared with ready-factor, setup slack improves
131.4 ps, hold slack improves 14.5 ps, area increases 1,666 µm², and routed
wire increases 59,540 µm. Both comparisons remain below the 1.2 ns target.
Power is a one-corner vectorless estimate using the flow's default activity,
not workload-derived power or signoff.

## Reproduction command

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out platform/directory/checkpoint/layout-v2-rider-select-p16/reproduced-route-20270101 \
  --jobs 1 --threads 1 \
  --ports 16 --period 1.2 --util 55 --core-only \
  --only directory_session_p16
```
