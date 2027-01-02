# P16 direct line-match candidate

This isolated follow-up starts from the completed static-write route branch
at `6afce148085a68c3e2cff3168f24513f7b55124c`. The measured setup path began
at `g_core[1].l1.out_line[2]`; inspection traced the first comparator arc
through a MUX used to select the bank's registered line-bit2 predecode. This
candidate removes that bank-side predecode state and restores direct full-line
equality in `dir_bank.sv`. The hypothesis is to shorten the requester-line
match on the now-critical path. No physical result is claimed yet.

## Validation

- `JOBS=4 bash verify.sh | diff -u verify.txt -` — passed; canonical replay
  matches byte-for-byte.
- `python3 sessions_mutants.py` — passed controls and rejected both directed
  session faults for RAM=0 and RAM=1.
- `python3 mutants.py` — passed; all data and policy mutation checks completed.
- `python3 formal/progress_mutants.py` — passed; 10/10 progress mutations were
  rejected. This is mutation coverage, not an unbounded liveness proof.

## Current matched run

One matched P16 route is active at
`/mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-staticwrite-directmatch-rerun-20270102/`.
At the last inspection, detailed-route optimization iteration 1 had reached
90% with 6,946 intermediate violations. The checksummed
`progress-snapshot-drt-opt1-90pct-20270102/` preserves the route-log prefix
through that entry. The sibling
`progress-snapshot-drt-opt0-90pct-20270102/` preserves iteration 0 at 90%
(9,017 intermediate violations), the route guide, synthesized netlist, and
synthesis log. These are progress artifacts, not final DRC. Final DEF/SPEF,
timing, area, power, and DRC outputs are pending. Do not restart or duplicate
the active route.

## Matched route

The pre-change static-write route is archived at
`experiment/p16-l1-static-write-20270102`, commit
`6afce148085a68c3e2cff3168f24513f7b55124c`. Before routing this candidate,
confirm no OpenROAD process is active and the output path does not exist. Run
once:

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out /mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-staticwrite-directmatch-rerun-20270102 \
  --jobs 1 --threads 1 --ports 16 --period 1.2 --util 55 \
  --core-only --only directory_session_p16
```

Compare final timing, hold, area, wire, vias, vectorless power, and final DRT
against the completed static-write route. Intermediate DRT counts are not final
DRC.
