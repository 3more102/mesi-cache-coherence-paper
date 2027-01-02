# P16 static-write timing experiment

This pointer records the isolated P16 experiment without duplicating its large
physical artifacts into the research branch. RTL and the completed route
archive are preserved on `experiment/p16-l1-static-write-20270102`, archive
commit `6afce148085a68c3e2cff3168f24513f7b55124c`.

- [Experiment README and validation](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-l1-static-write-20270102/platform/directory/checkpoint/v2-wip-l1-static-write-p16-20270102/README.md)
- [Final DEF/SPEF/netlists, reports, summary, exit status, and SHA-256 manifest](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-l1-static-write-20270102/platform/directory/checkpoint/v2-wip-l1-static-write-p16-20270102/final-route-20270102/README.md)

Source commit `7bb674f` adds per-set/per-word L1 cache writes atop the
predecode-only parent. The 207-case byte-identical replay, directed RAM=0/1
session mutation checks, 35/35 data/policy mutations, and 10/10 progress
mutations passed before the route.

The matched P16 route exited 0 with zero final detailed-route violations and
an empty DRC report. Against the 1.2 ns target, setup WNS is −0.662593 ns,
hold WNS is +0.016466 ns, area is 53,079 µm², wire is 800,364 µm, vias are
301,770, and vectorless total power is 45.34564 mW. The derived
slack-adjusted period is 1.862593 ns (536.886 MHz). The path is
`g_core[1].l1.out_line[2]` → `req_ready[10]`; target timing still misses by
662.593 ps. The route is not signoff.

Command:

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk --openroad /opt/or/usr/bin/openroad \
  --out /mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-staticwrite-rerun-20270102 \
  --jobs 1 --threads 1 --ports 16 --period 1.2 --util 55 \
  --core-only --only directory_session_p16
```

All earlier progress snapshots remain separately archived and clearly marked
intermediate; no route is currently running.
