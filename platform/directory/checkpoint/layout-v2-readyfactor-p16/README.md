# P16 ready-factor candidate route

This completed one-corner Nangate45 route measures the V2 WIP ready-factor
candidate. It is **not** a timing-closure result: setup slack is 68.8 ps worse
than the previously archived P16 RIDE/session route.

## Reproduction

Run from the repository root:

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out /tmp/v2-layout-p16-readyfactor-restart \
  --jobs 1 --threads 1 \
  --ports 16 --period 1.2 --util 55 --core-only \
  --only directory_session_p16
```

The run used branch `research/directory-coherence-20261231` at source commit
`1111c38d0a6190ae838a6f61c3ab7ffe78e9b7c9`. The physical-flow WIP source
hashes were:

| Input | SHA-256 |
|---|---|
| `v2-wip/dir_l1.sv` | `b8418b71ada85532a87fd20c25b9b22ed0527ad08f198d9538467837608d354c` |
| `v2-wip/dir_bank.sv` | `d2da8207fffff11f4b3414901da92a27f5556c3f60d5f82e79dbb3b174d52c83` |
| `v2-wip/mesi_directory.sv` | `eff3a3979e2996675086ff08f19ca079dccb9232650faacd3908c7121807355f` |
| `v2-wip/layout.py` | `5267ab1e12472478f561e0656c641ece6b2f0b1bed6d56791f2353ce43cc955e` |
| `v2-wip/route.tcl` | `04956fdc3bbf4cdf3684e795fa3892ff49c21399da7e143e4e6d0589f93f37f3` |
| `v2-wip/pdk.sha256` | `90046056107004ef9e26af47a2b9c4826070e4346ed548c27b0b3f291ca0f231` |

Tool versions: OpenROAD `26Q4-5229-g4460b8d2ae`; Yosys `0.52`
(`fee39a3284c90249e1d9684cf6944ffbbcbb8f90`). The PDK input fingerprints
remain in `v2-wip/pdk.sha256`.

## Results

| Metric | Prior P16 RIDE/session | Ready-factor candidate |
|---|---:|---:|
| Target period | 1.2000 ns | 1.2000 ns |
| Setup slack | -0.7950 ns | -0.8638 ns |
| Hold slack | +0.0399 ns | +0.0176 ns |
| Achieved period | 1.9950 ns | 2.0638 ns |
| Fmax | 501.3 MHz | 484.5 MHz |
| Area | 51,419 µm² | 51,766 µm² |
| Utilization | 65% | 66% |
| Routed wire | 770,368 µm | 776,764 µm |
| Dynamic power estimate | 42.8847 mW | 42.9715 mW |
| Leakage power estimate | 1.1828 mW | 1.1945 mW |
| Final detailed-route violations | 0 | 0 |

`comparison.csv` stores the machine-readable values. The ready-factor route
uses 31,538 synthesized cells. Its setup-critical path is now an internal
register-to-register path from `g_core[4].l1.out_line[2]` to
`g_core[0].l1.out_line[0]`; the earlier candidate's worst path was
`rst` to `req_ready[6]`. Despite that path change, achieved period worsened
by 68.8 ps, area increased by 347 µm², and routed wire increased by 6,396 µm.
This candidate therefore did not improve the measured P16 physical result.

Power is vectorless: the route script sets global activity to 0.1 and duty to
0.5. This is one typical corner, core-only, and is not signoff; no LVS or
foundry DRC was run. Detailed routing converged from 13,490 intermediate
violations to zero. The final `drc.rpt` is empty, and the route log ends with
`RESULT vias_wires done`.

The archive preserves synthesis and route logs, synthesized and final
gate-level netlists, final DEF/SPEF, the route guide, and the final DRC report.
The route guide is an intermediate artifact; the final DEF/SPEF and logs are
the primary physical evidence. `SHA256SUMS` covers the archived files.
