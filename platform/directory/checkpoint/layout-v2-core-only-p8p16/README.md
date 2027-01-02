# Matched P8/P16 core-only Nangate45 routes (WIP)

This directory contains final route evidence for all four designs in the
batch. Every route log contains `RESULT vias_wires done`, every detailed-route
DRC report is empty, and the flow reported zero router violations. These are
comparative one-corner results, not signoff. Two partial route-log snapshots
are retained alongside the completed P16 session route under
`directory_session_p16/` for provenance.
The machine-readable four-route summary is [`summary.csv`](summary.csv), with
its own hash manifest.

## Completed P8 default-directory result (`RIDE=0`, sessions off)

| Metric | Result |
|---|---:|
| Target period | 1.2000 ns |
| Setup slack | -0.1871 ns |
| Hold slack | +0.0674 ns |
| Achieved period | 1.3871 ns |
| Maximum frequency | 721.0 MHz |
| Area | 25,143 µm² |
| Reported utilization | 63% |
| Routed wire length | 278,886 µm |
| Router violations | 0 |
| Vectorless dynamic power | 21.4584 mW |
| Vectorless leakage power | 0.5583 mW |

The setup-critical path is register-to-register: `_25403_` maps to
`g_bank[2].bank.left[1]` and `_26583_` maps to
`g_bank[3].bank.mem[3][1]`. The intermediate mapped cells are generic; full
RTL-cone attribution remains open. This route misses the 1.2 ns target by
187.1 ps. Power is vectorless under the flow's fixed 10% activity assumption;
this is not signoff.

`directory_p8/` preserves the final DEF/SPEF, synthesis and route logs, empty
router DRC report, and per-file hashes. Generated `net.v`, `final.v`, and
route-guide files were omitted to keep the archive focused on final physical
evidence.

## Completed P16 default-directory result (`RIDE=0`, sessions off)

| Metric | Result |
|---|---:|
| Target period | 1.2000 ns |
| Setup slack | -0.6510 ns |
| Hold slack | +0.0364 ns |
| Achieved period | 1.8510 ns |
| Maximum frequency | 540.2 MHz |
| Area | 47,896 µm² |
| Reported utilization | 65% |
| Routed wire length | 722,473 µm |
| Router violations | 0 |
| Vectorless dynamic power | 40.6190 mW |
| Vectorless leakage power | 1.1034 mW |

The setup-critical path is register-to-register, from generic mapped register
`_47243_` to `g_bank[2].bank.mem[3][8]`; the startpoint and intermediate logic
are not fully mapped to RTL. This route misses the 1.2 ns target by 651.0 ps.
`directory_p16/` preserves final DEF/SPEF, synthesis and route logs, the empty
DRC report, and its hash manifest.

## Completed P16 RIDE/session result

This variant uses `RIDE=3`, `SESSION=128`, and `LINGER=24`. It changes both
RIDE and session settings relative to the baseline, so it is not a
session-only ablation.

| Metric | Result |
|---|---:|
| Target period | 1.2000 ns |
| Setup slack | -0.7950 ns |
| Hold slack | +0.0399 ns |
| Achieved period | 1.9950 ns |
| Maximum frequency | 501.3 MHz |
| Area | 51,419 µm² |
| Reported utilization | 65% |
| Routed wire length | 770,368 µm |
| Router violations | 0 |
| Vectorless dynamic power | 42.8847 mW |
| Vectorless leakage power | 1.1828 mW |

The setup-critical path is a reset-to-ready I/O path from input `rst` to
output `req_ready[6]`, not an internal data-merge path. The report shows
`rst` driving a high-fanout buffer tree (fanout 480) and L1 arbitration logic.
In RTL, `req_ready` is derived from `want_core` and `pr_ready`, both gated by
`rst` (`dir_l1.sv`). The 0.795 ns miss includes the flow's 0.240 ns input and
0.240 ns output delays. `directory_session_p16/` preserves final DEF/SPEF, the
completed route and synthesis logs, the empty DRC report, both earlier partial
route-log snapshots, and a SHA-256 manifest. Vectorless power is not signoff.

## Completed P8 RIDE/session result

This variant uses `RIDE=3`, `SESSION=128`, and `LINGER=24`. It is not a
session-only ablation against the baseline because RIDE is also enabled.

| Metric | Result |
|---|---:|
| Target period | 1.2000 ns |
| Setup slack | -0.5766 ns |
| Hold slack | +0.0426 ns |
| Achieved period | 1.7766 ns |
| Maximum frequency | 562.9 MHz |
| Area | 28,482 µm² |
| Reported utilization | 64% |
| Routed wire length | 334,753 µm |
| Router violations | 0 |
| Vectorless dynamic power | 23.5251 mW |
| Vectorless leakage power | 0.6467 mW |

The setup-critical path starts at `_29560_`, which maps to
`g_core[1].l1.out_left[1]`, and ends at output `req_ready[1]`. The intermediate
mapped cells are generic; full RTL-cone attribution remains open. This route
misses the target by 576.6 ps. As with the baseline, vectorless power uses a
fixed activity assumption and is not signoff. `directory_session_p8/` preserves
final DEF/SPEF, synthesis and route logs, the empty DRC report, and its hash
manifest.

## Reproduction and frozen inputs

The batch was launched at branch commit
`e0ee5de0902312b0e79e6567cf64c27dd1511fb1` with the command:

```bash
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk --openroad /opt/or/usr/bin/openroad \
  --out /tmp/v2-layout-core-p8p16 --jobs 1 --threads 1 \
  --ports 8 16 --period 1.2 --util 55 --core-only \
  --only directory_p8 directory_session_p8 directory_p16 directory_session_p16
```

P8 and P16 use `BANKS=4`, `AW=5`, `DW=8`, `SETS=4`, `LINE_WORDS=2`,
`MEM_CYCLES=0`, and default `HOP=2`. Baselines use `RIDE=0` and sessions off;
each comparison variant uses `RIDE=3`, `SESSION=128`, and `LINGER=24`. The
common script checks `/opt/pdk` against `pdk.sha256`. Source hashes at launch:

| Source | SHA-256 |
|---|---|
| `layout.py` | `5267ab1e12472478f561e0656c641ece6b2f0b1bed6d56791f2353ce43cc955e` |
| `route.tcl` | `04956fdc3bbf4cdf3684e795fa3892ff49c21399da7e143e4e6d0589f93f37f3` |
| `pdk.sha256` | `90046056107004ef9e26af47a2b9c4826070e4346ed548c27b0b3f291ca0f231` |
| `dir_l1.sv` | `21ca64864095fcc779ee5feb52e2e9d2087323048f89b043e3a354661d04ae16` |
| `dir_bank.sv` | `d2da8207fffff11f4b3414901da92a27f5556c3f60d5f82e79dbb3b174d52c83` |
| `mesi_directory.sv` | `eff3a3979e2996675086ff08f19ca079dccb9232650faacd3908c7121807355f` |

The flow uses one typical Nangate45 corner, a 1.2 ns clock, and vectorless
power. It is comparative physical-design evidence, not foundry signoff.
