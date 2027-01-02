# P16 static per-set L1 write-decode candidate

This isolated timing experiment starts from
`experiment/p16-line-bit2-predecode-20270101`, which preserves the completed
line-bit2 predecode route and its negative timing result. It changes only
`platform/directory/checkpoint/v2-wip/dir_l1.sv`.

## Change

The final predecode route's measured path starts at
`g_core[10].l1.out_line[3]` and ends at `g_core[7].l1.cache[0][6]`. Netlist
inspection traced the endpoint through the L1 cache write-enable mux. In the
RTL, that write used a dynamic `wset = fill ? aset : rset` plus a shared
`fill ? filled : req_data` data mux. This candidate expands writes into static
per-set/per-word branches: fills write `aset`, while a local store writes
`rset/rword` only when `fill` is false. This preserves fill priority and
removes the dynamic set and shared data selection from that write path.

## Final results

The matched P16 route completed with wrapper exit code 0. Its final detailed
route reports zero violations and the archived `drc.rpt` is empty; this
Nangate45 flow is not foundry DRC or LVS signoff. Full DEF, SPEF, routed and
synthesized netlists, guide, logs, summary, source lock, exit status, and
SHA-256 manifest are in `final-route-20270102/`.

| Metric | Static-write result |
|---|---:|
| Target period | 1.200000 ns |
| Setup WNS | −0.662593 ns |
| Hold WNS | +0.016466 ns |
| Critical-path arrival / required | 1.6226 / 0.9600 ns |
| Slack-adjusted period | 1.862593 ns |
| Derived slack-adjusted frequency | 536.886 MHz |
| Cell area | 53,079 µm² |
| Reported utilization (55% requested) | 66% |
| Final routed wire length | 800,364 µm |
| Final vias | 301,770 |
| Final detailed-route violations | 0 |
| Vectorless dynamic / leakage / total power | 44.11605 / 1.229590 / 45.34564 mW |

The actual worst setup path runs from `g_core[1].l1.out_line[2]` (mapped flop
`_56098_`) to the `req_ready[10]` output. Data arrival is 1.6226 ns and
required time is 0.9600 ns, including 0.2400 ns external output delay. The
cache-write path targeted by this change is no longer the limiting path.

Compared with the predecode-only parent route under the same P16 flow, setup
WNS improves by 133.292 ps, area falls by 367 µm², and routed wire falls by
23,504 µm. Hold slack falls by 3.669 ps, vias increase by 10,364, and
vectorless total power increases by 0.35093 mW. This is a measured
improvement over that parent, but it still misses the 1.2 ns target by
662.593 ps; timing closure has not been achieved.

The prior one-hot-selector route is also a useful context point, but the
static-write candidate includes both the predecode and write-decode changes,
so that comparison does not isolate either change. The earlier route-stage
snapshots remain preserved as intermediate progress only; none is final DRC.

## Validation completed

- `JOBS=4 bash verify.sh | diff -u verify.txt -` — exit 0; canonical 207-case
  output matched byte-for-byte.
- `python3 sessions_mutants.py` — exit 0; RAM=0/1 controls passed and both
  injected session faults were rejected in both modes.
- `python3 mutants.py` — exit 0; all 35 data/policy mutations were detected.
- `python3 formal/progress_mutants.py` — exit 0; all 10 progress mutations
  were detected. This is mutation coverage, not a liveness proof.

## Reproduction and follow-up

The archived route used source commit `7bb674f41f1cd582150a4b961ff12026d0b2f86c`
and completed with the command:

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out /mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-staticwrite-rerun-20270102 \
  --jobs 1 --threads 1 --ports 16 --period 1.2 --util 55 \
  --core-only --only directory_session_p16
```

For the next timing experiment, target the newly measured
`g_core[1].l1.out_line[2]` → `req_ready[10]` path through request/bank/probe
arbitration. Keep it on a separate branch and compare only against these
archived final results. A zero DRT count is not foundry DRC or LVS signoff.
