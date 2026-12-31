# Partial matched P8/P16 core-only Nangate45 route

This directory is a WIP checkpoint from the four-design batch. At this
checkpoint, only the default-directory P8 route has finished. Its `route.log`
contains `RESULT vias_wires done`, the detailed-route DRC report is empty, and
the flow reported zero router violations. P8 session and both P16 designs are
still running or queued in the sandbox; do not launch a duplicate batch.

## Completed P8 default-directory result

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

The setup-critical path is register-to-register (`_25403_` to `_26583_` in
the mapped netlist) and traverses a multi-stage logic path. The current
post-route report does not map those synthesized cell names back to RTL.
This route misses the 1.2 ns target by 187.1 ps. Power is vectorless under the
flow's fixed 10% activity assumption; this is not signoff.

`directory_p8/` preserves the final DEF/SPEF, synthesis and route logs, empty
router DRC report, and per-file hashes. Generated `net.v`, `final.v`, and
route-guide files were omitted to keep the archive focused on final physical
evidence.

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

The P8 baseline uses `BANKS=4`, `AW=5`, `DW=8`, `SETS=4`,
`LINE_WORDS=2`, `MEM_CYCLES=0`, default `HOP=2`, `RIDE=0`, and sessions off.
The common script checks `/opt/pdk` against `pdk.sha256`. Source hashes at
launch:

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
