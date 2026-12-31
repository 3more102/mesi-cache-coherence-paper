# Checkpoint, 2026-12-31

Branch `research/directory-coherence-20261231`, draft PR #2. `main` is untouched (44ccf75).

## Two RTL versions

| Version | Where | State |
|---|---|---|
| V1, riding | `platform/directory/*.sv`, RTL from commit `4e8c70c` | Verified; see below |
| V2, adds line sessions and optional RAM storage | `platform/directory/checkpoint/v2-wip/` | **WIP**; not merged into the main folder |

V2 idea: when stores share a transaction, the home bank keeps the line open
and serves arrivals in place. It ends on a cycle budget, an idle limit, or by
handing the line over when other lines wait. Parameters SESSION, LINGER, RAM.
All default to 0, which reproduces V1.

## Done

- V1 simulation: 207 of 207 runs (`verify.txt`). 22 of 22 faults (`mutants.txt`).
- V1 proofs: 69 of 69 jobs (`formal/outcomes.txt`), 2 to 32 cores at small fixed sizes.
- V1 response bound (no deadlock or starvation): proven up to 16 cores.
- V1 sweep: 7,870 runs, `results/sweep.csv`.
- Locality-Aware baseline: 48 of 48 checks, 1,580 runs, `results/locality.csv`.
- V1 Nangate45 layouts at 2, 4 and 8 cores: `results/layout-v1.csv`. No router violations. All 4- and 8-core designs miss the 1.2 ns target.
- V1 mapped cells and iCE40: `results/physical.csv`.
- V2 with sessions off matches all 207 V1 runs byte for byte.
- V2 with sessions on: coherence proven in individual runs at 2, 4, 8 and 16 cores, response bound at 4 cores with a short session.

## Known problems

- **Rounded columns.** A format error rounded `mean_latency` and `jain` to
  whole numbers in the V1 sweep. The original is
  `checkpoint/raw/sweep-v1-7870-rows-ROUNDED-COLUMNS.csv`. `results/sweep.csv`
  leaves both columns blank. All other columns are exact. The corrected RTL
  display format was checked against the raw row's integer measurements.
  Rerun all 7,870 experiments to restore mean latency and Jain fairness;
  neither value can be derived from the retained integer columns.
- `checkpoint/raw/sweep-superseded-pre-ride.csv` predates riding. Do not cite it.
- `results/fpga-ecp5-v1-PARTIAL.csv` (superseded by complete results) is superseded by the complete `results/fpga-ecp5-v1.csv`.
- V2's earlier random data-fault test caught 33 of 35 mutations. The current
  combined suite rejects 35/35: directed session tests catch both prior
  survivors in RAM=0 and RAM=1 modes. The old-owner mutant violates the
  open-session directory invariant. The handover mutant violates the
  store-only handover policy; no data corruption has been shown for it.
- V2 progress mutation checks now reject 10 of 10 injected faults with BMC at
  4 cores. The unbounded-hold fault requires HOLD=4/GAP=2 to be observable.
- V2 speed numbers are a pilot: one seed, 16 cores, taken before the RAM edits
  (table below).
- V2 4-core layout still misses 1.2 ns, by 0.0033 ns. It drops the measurement
  outputs and V1 layouts do not, so the two are not directly comparable.
- V2 response bound at session 128, 4 cores, 2 banks: solver timed out at 200 s.
- FPGA (ECP5-85k, out-of-context, 3 seeds): all 16 V1 configurations route, but the 16-core directory RIDE variant runs at only 35.55 MHz median and uses 19,781 LUT4s / 3,288 FFs. No design mapped directory/cache storage to BRAM. These results do not meet the 100 MHz requested target.
- `checkpoint/formal/` holds logs of every attempt, including failed
  intermediate invariants. Only `formal/outcomes.txt` is the V1 result.
- `README.md` in `platform/directory` still describes V1 as in progress.
- No figures yet. The manuscript has no results section.

V2 pilot, saturated false sharing, cycles: snooper 5,171, riding 5,789,
session 128/24 4,613. Worst pilot loss against riding: about 3%.

## Finalized after checkpoint

| Job | Last state |
|---|---|
| ECP5 routing of V1 | All 16 design configurations completed, 3 seeds each. See `platform/directory/results/fpga-ecp5-v1.csv`; exact compressed route logs and synthesis logs are in `checkpoint/fpga-ecp5/`. No configuration inferred BRAM. |
| 32-core response bound | Yices passed the base case but timed out during induction after 56:41 wall clock; no proof or counterexample. See `checkpoint/formal/b32.log`. |

An extended V1 proof matrix was stopped on purpose after 34 jobs, all passing
(`checkpoint/logs/fm2_v1.err`).

## Continued verification

- After adding the directed checks, the V2 `SESSION=0` replay again matched
  all 207 archived runs byte for byte (`JOBS=2 bash verify.sh`). Totals:
  297,360 operations, 9,979,534 checks, 8,021 stale-PUTM cases, 8,021
  victim-buffer probes, 3,158 refetches, 27,836 forwarded stores, 278,944
  overlapping-bank cycles, and 14,943 rides. This does not validate sessions
  enabled.
- V2 directed session test: store requests open a session; a later read to the
  session line competes with a pending request to another line. The control
  passes. The two formerly surviving mutations fail the directed test under
  both RAM=0 and RAM=1.
- V2 BMC: both mutations produce counterexamples at step 7 with
  `SESSION=4`, `LINGER=2`, four cores and two banks. The related SBY logs are
  in the continuing-work checkpoint when committed.
- V2 progress mutations: 10/10 rejected at bounded depth 40. This is bounded
  mutation evidence, not an unbounded liveness proof.
- The corrected formatter reproduces expected fractional output on a sample
  run (`mean_latency=2.3835`, `jain=1.00000`) while matching the raw run's
  integer metrics. The full 7,870-row recovery is now running from an
  immutable copy of V1 commit `4e8c70c`; only the CSV display format changed.
  The planned keys exactly match the preserved raw sweep. No recovered dataset
  is claimed until the run and CSV validator both pass.

## Resume

Tools: Icarus 12, Verilator 5.032, Yosys 0.52, SymbiYosys 0.52, Yices 2.7.0,
Z3 4.13.3, nextpnr 0.9, OpenROAD 26Q4-5229-g4460b8d2ae. PDK files: OpenROAD-flow-scripts
commit ec7b45db, hashes in `pdk.sha256`, Liberty renamed `typ.lib`.

```bash
git checkout research/directory-coherence-20261231
cd platform/directory
bash verify.sh | diff verify.txt -                    # V1
python3 formal/matrix.py --out /tmp/fm --jobs 3       # V1 proofs, extended list
python3 analyze.py --no-figures                       # tables from the sweep
python3 fpga.py --out /tmp/e5 --jobs 1                # finish ECP5
python3 formal/run.py --out /tmp/b32 --timeout 7200 --progress --PORTS 32 --SETS 1 --LINE_WORDS 1 --AW 1 --DW 1
# V2: its scripts expect the repository layout, so work in place
cp -r checkpoint/v2-wip /tmp/directory && mkdir -p /tmp/rtl && cp ../rtl/mesi_scalable.sv /tmp/rtl/
cd /tmp/directory
bash verify.sh | diff verify.txt -
python3 mutants.py
python3 formal/run.py --out /tmp/s4 --PORTS 4 --SETS 1 --AW 2 --DW 1 --SESSION 4 --LINGER 2 --progress
```

Next steps, in order:

1. Explain the two uncaught V2 faults. Run the V2 progress faults.
2. Add V2 session jobs to `formal/matrix.py`, run the full matrix.
3. Copy V2 into `platform/directory`. Add SESSION and LINGER to `sweep.py`.
4. Measure V2 at 2 to 32 cores with five seeds. Re-measure V1 fairness.
5. Re-route all designs without measurement outputs. Fix the 4-core timing.
6. Measure RAM=1 on ECP5 at realistic cache sizes.
7. Application traces, figures and the manuscript results section.

`checkpoint/scripts/` holds the one-off scripts from `/tmp`. They contain
absolute sandbox paths and are kept as a record.
