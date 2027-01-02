# P16 direct line-match candidate

This isolated follow-up starts from the completed static-write route branch
at `6afce148085a68c3e2cff3168f24513f7b55124c`. The measured setup path began
at `g_core[1].l1.out_line[2]`; inspection traced the first comparator arc
through a MUX used to select the bank's registered line-bit2 predecode. This
candidate removes that bank-side predecode state and restores direct full-line
equality in `dir_bank.sv`. The hypothesis is to shorten the requester-line
match on the now-critical path. The completed matched-route measurement is
reported below.

## Validation

- `JOBS=4 bash verify.sh | diff -u verify.txt -` — passed; canonical replay
  matches byte-for-byte.
- `python3 sessions_mutants.py` — passed controls and rejected both directed
  session faults for RAM=0 and RAM=1.
- `python3 mutants.py` — passed; all data and policy mutation checks completed.
- `python3 formal/progress_mutants.py` — passed; 10/10 progress mutations were
  rejected. This is mutation coverage, not an unbounded liveness proof.

## Completed matched run

The one matched P16 route completed with wrapper exit status 0 and zero final
detailed-route violations. Its full final DEF/SPEF, netlists, route guide,
synthesis/routing logs, empty DRC report, source lock, summary, and SHA-256
manifest are in
[`final-route-20270102/`](final-route-20270102/). The empty DRC report is not
foundry DRC, LVS, or signoff evidence.

Setup WNS is −0.667655 ns and hold WNS is +0.045698 ns at the 1.2 ns target.
Area is 53,025 µm² at 66% reported utilization, routed wire is 811,777 µm,
vias are 302,612, and vectorless dynamic/leakage/total power is
44.04357/1.233781/45.27736 mW. The measured path is
`g_bank[0].bank.line[2]` → `req_ready[1]`; the slack-adjusted period is
1.867655 ns (535.431 MHz derived), missing the target by 667.655 ps. Compared
with the paired static-write candidate, setup is 5.062 ps worse; direct
line-match did not improve timing or close the target.

The earlier checksummed route-log progress snapshots remain separately
preserved and labeled intermediate; none is presented as final DRC.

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
