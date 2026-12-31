# Matched P4 core-only route at 45% requested utilization

These OpenROAD/Nangate45 runs used the same P4 core-only configurations and
1.2 ns target as `layout-v2-core-only-p4/`; the only route change was the
requested placement utilization (`--util 45`). Measurement-only event
outputs and `bank_busy` are removed from both designs. This is a sensitivity
check, not timing closure or signoff.

| Design | Setup slack | Achieved period | Area | Routed utilization | Wire | Router violations |
|---|---:|---:|---:|---:|---:|---:|
| V2 default directory | -43.9 ps | 1.2439 ns | 11,411 µm² | 48% | 107,613 µm | 0 |
| V2 `SESSION=128`, `LINGER=24` | -14.2 ps | 1.2142 ns | 12,762 µm² | 50% | 120,544 µm | 0 |

Both designs miss 1.2 ns. Relative to the earlier 55% request, this lower
requested utilization worsened achieved period: the default route moved from
1.1950 to 1.2439 ns, while the session route moved from 1.2033 to 1.2142 ns.
The session version is still 29.7 ps faster than the default at this setting,
at an 11.8% area and 12.0% wire increase. These results do not establish that
session logic caused the timing difference.

The worst setup path is register-to-register in each routed netlist:

- Default: `g_bank[1].bank.left[0]` → `g_bank[1].bank.mem[7][5]`, -43.9 ps.
- Session: `g_bank[0].bank.left[5]` → `g_bank[1].bank.mem[7][15]`, -14.2 ps.

Raw `route.log`, `synth.log`, empty router `drc.rpt`, final DEF, and extracted
SPEF are preserved per design. The one-row machine-readable summary is
`results/layout-v2-core-only-p4-util45.csv`. The flow used one typical
Nangate45 corner and vectorless power; it did not run LVS or foundry signoff.

Command, from `platform/directory/checkpoint/v2-wip`:

```bash
python3 layout.py --pdk /opt/pdk --openroad /opt/or/usr/bin/openroad \
  --out /tmp/v2-layout-core-p4-util45 --jobs 1 --threads 1 --ports 4 \
  --util 45 --core-only --only directory_p4 directory_session_p4
```
