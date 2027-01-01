# Matched P16 grant-ready candidate route

## Final results

The isolated candidate route exited successfully (`exit_code=0`) using the
same Nangate45 P16 flow and constraints as the
[baseline reproduction](https://github.com/3more102/mesi-cache-coherence-paper/blob/research/directory-coherence-20261231/platform/directory/checkpoint/layout-v2-rider-select-p16/reproduced-route-20270101/README.md).
The final summary, DRT report, extraction,
timing path, and power report are in `directory_session_p16/`; the zero-byte
`drc.rpt`, successful wrapper exit, and final summary are archived. This flow
does not perform LVS or foundry signoff.

| Metric | Candidate result |
|---|---:|
| Target period | 1.2000 ns |
| Setup slack | -0.7324 ns |
| Hold slack | +0.0321 ns |
| Critical-path arrival / required | 1.6924 / 0.9600 ns |
| Slack-adjusted period | 1.9324 ns |
| Derived frequency | 517.5 MHz |
| Cell area | 53,432 µm² |
| Reported utilization (55% requested) | 66% |
| Final routed wire length | 836,304 µm |
| Final detailed-route violations | 0 |
| Total vias | 292,643 |
| Vectorless dynamic / leakage / total power | 43.7690 / 1.2274 / 44.9964 mW |

The candidate misses the 1.2 ns target by 0.7324 ns. Its worst setup path is
the register-to-output path from `g_bank[3].bank.line[2]` to `req_ready[1]`;
the report includes the 0.2400 ns external output delay. The worst hold slack
is +0.0321 ns.

## Comparison with the baseline

The final summary metrics are identical to the same-source baseline
reproduction, including setup/hold slack, area, utilization, routed wire,
power, and zero final DRT violations. `final.def`, `final.v`, `net.v`,
`route.guide`, and the empty `drc.rpt` are byte-identical to the baseline.
The extracted `final.spef` differs only in its generated `*DATE` header; the
remaining content is byte-identical. The synthesized logic and physical
implementation therefore did not change. This grant-ready rewrite is a
measured neutral result, not a timing improvement; both routes still miss the
target.

The baseline reproduction's comparison against earlier P16 implementations
is in its [archived README](https://github.com/3more102/mesi-cache-coherence-paper/blob/research/directory-coherence-20261231/platform/directory/checkpoint/layout-v2-rider-select-p16/reproduced-route-20270101/README.md).
Relative to those runs, this candidate has the same 62.6 ps setup improvement
over prior RIDE/session and 131.4 ps over ready-factor, with the same area and
wire tradeoffs as the baseline reproduction. Those earlier implementations
also miss the 1.2 ns target.

Intermediate DRT snapshots remain preserved in the `progress-snapshot-*`
directories. Their iteration counts are not final DRC results.

## Candidate and source

This run uses the isolated `experiment/p16-grant-ready-20270101` branch and
tests the grant-ready gating change in `dir_bank.sv`:

```systemverilog
assign gr_valid=riding ? pick : due ? {{(PORTS-1){1'b0}},1'b1}<<src : 0;
```

The source file SHA-256 at launch is
`b5865ea601ddc0628d764a4580720c40a0e9d50111d4d74770f7eef8c55c6b71`.
Its replay and mutation regression passed before routing. This physical run is
not a response-property proof.

## Matched settings

- Nangate45, OpenROAD `26Q4-5229-g4460b8d2ae`
- 16 ports, 1.2 ns target period
- 55% requested utilization, core-only flow
- One job and one thread

## Reproduction command

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out platform/directory/checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101 \
  --jobs 1 --threads 1 \
  --ports 16 --period 1.2 --util 55 --core-only \
  --only directory_session_p16
```

The final candidate artifacts and their SHA-256 manifest are archived in this
directory. The matched baseline reports and earlier P16 comparisons are linked
above.
