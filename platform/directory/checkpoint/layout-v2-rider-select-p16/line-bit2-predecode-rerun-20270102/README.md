# P16 line-bit predecode: completed routed result

## Result

The isolated P16 predecode route completed with wrapper exit code 0. Detailed
routing ended with **0 violations**, and the final `drc.rpt` is empty (0
bytes). This is the OpenROAD flow's detailed-route result, not foundry DRC,
LVS, or signoff.

| Metric | Final result |
| --- | ---: |
| Target clock period | 1.200000 ns |
| Setup WNS | −0.795885 ns |
| Hold WNS | +0.020135 ns |
| Slack-adjusted period | 1.995885 ns |
| Derived slack-adjusted frequency | 501.031 MHz |
| Design area | 53,446 µm² |
| Reported utilization | 66% |
| Routed wire length | 823,868 µm |
| Vias | 291,406 |
| Detailed-route violations | 0 |
| Vectorless dynamic power estimate | 43.76773 mW |
| Vectorless leakage estimate | 1.226975 mW |
| Vectorless total power estimate | 44.99471 mW |

The setup path starts at `g_core[10].l1.out_line[3]` (mapped flop
`_55416_`) and ends at `g_core[7].l1.cache[0][6]` (mapped flop `_55058_`).
The routed path has a long XNOR/OAI/NOR/NAND/mux chain with multiple inserted
buffers; data arrival is 2.2046 ns and required time is 1.4087 ns. This is the
measured critical path in this result, not the original line-bit comparison
path. The hold path is `req_addr[53]` to `_55429_`, with +0.0201 ns slack.

The candidate **does not meet the 1.2 ns target**. Its setup slack is 63.5 ps
worse than the same-source P16 reproduction (`−0.732391 ns`), while hold
slack is 12.0 ps lower. Area is 14 µm² higher and routed wire is 12,436 µm
lower than that reproduction. The total power estimates differ by only
−0.00165 mW. The predecode experiment therefore moved the observed critical
path but did not close timing; the results do not support adopting it as a
timing improvement.

For additional context, prior P16 archives report:

| Implementation | Setup WNS | Hold WNS | Area | Wire | DRT violations |
| --- | ---: | ---: | ---: | ---: | ---: |
| Prior RIDE/session | −0.7950 ns | +0.0399 ns | 51,419 µm² | 770,368 µm | 0 |
| Prior ready-factor | −0.8638 ns | +0.0176 ns | 51,766 µm² | 776,764 µm | 0 |
| Same-source reproduction | −0.732391 ns | +0.032115 ns | 53,432 µm² | 836,304 µm | 0 |
| Line-bit predecode | −0.795885 ns | +0.020135 ns | 53,446 µm² | 823,868 µm | 0 |

Power is a vectorless estimate from this single-corner OpenROAD flow. The
derived frequency is `1000 / (1.2 ns − setup WNS)` and is not an independent
frequency sweep.

## Reproduction

The routed RTL came from
`experiment/p16-line-bit2-predecode-20270101` at source commit
`d6c94373d7f22785f293ef6f6c51215240c83cad`. The `dir_bank.sv` SHA-256 was
`c618dd14645ee40ddb9f5f50881fe1a7b78e81797bb929555882534d2bc1ade6`.

OpenROAD reported version `26Q4-5229-g4460b8d2ae`. The run used one job,
one OpenROAD thread, P16, a 1.2 ns target, 55% requested utilization, and the
core-only flow. Exact command:

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out /mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-predecode-rerun-20270102 \
  --jobs 1 --threads 1 --ports 16 --period 1.2 --util 55 \
  --core-only --only directory_session_p16
```

The final netlists, DEF, SPEF, route guide, DRC report, synthesis log, and
completed route log are preserved in `directory_session_p16/`. Progress logs
are preserved in the sibling `progress-snapshot-*` directories, each with its
own SHA-256 manifest. `summary.csv` records the final parsed metrics. The
exact final DEF/SPEF and reports are from this completed run; earlier
progress snapshots are not final DRC evidence.
