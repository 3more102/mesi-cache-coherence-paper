# Checkpoint, 2027-01-02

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

- V1 simulation: 207 of 207 runs (`verify.txt`). The prior full mutation suite
  detected 22 of 22 faults; after the ready-path factoring, its
  `hit-during-probe` edit was retargeted and the focused mutant is detected.
  The full 207-case replay and 22-fault mutation suite subsequently passed in
  CI at commit `1111c38`.
- V1 proofs: 69 of 69 jobs (`formal/outcomes.txt`), 2 to 32 cores at small fixed sizes.
- V1 response bound (no deadlock or starvation): proven up to 16 cores.
- V1 sweep: 7,870 runs, `results/sweep.csv`.
- `python3 platform/directory/validate_research_integrity.py` checks the
  recovered and extended V1 sweeps, the V2 session matrix, twenty-three SHA-256
  manifests, and `research/status.json`; the complete suite passes.
- Recovery/provenance pushed in `3ab3000`; the full V2 session matrix and
  analysis pushed in `cc70c9c` on the research branch. `main` remains
  unchanged.
- Locality-Aware baseline: 48 of 48 checks, 1,580 runs, `results/locality.csv`.
- The existing Locality-Aware matrix was reused rather than rerun; its
  validator confirms all 1,580 planned keys and 490 matched RIDE comparisons.
  At PCT=4, RIDE's geometric-mean cycle ratio is 1.265× at P2, 1.398× at P4,
  1.549× at P8, 1.704× at P16, and 1.874× at P32. P16 thresholds 2/4/8 yield
  1.643×/1.704×/1.910×. See `results/locality-analysis.md`; this is only a
  simplified simulation reimplementation, not the authors' code.
- V1 Nangate45 layouts at 2, 4 and 8 cores: `results/layout-v1.csv`. No router violations. All 4- and 8-core designs miss the 1.2 ns target.
- V1 mapped cells and iCE40: `results/physical.csv`.
- V2 with sessions off matches all 207 V1 runs byte for byte.
- V2 with sessions on: coherence proven in individual runs at 2, 4, 8 and 16 cores, response bound at 4 cores with a short session.
- The first-order batch model now includes idealized throughput and mean
  post-admission latency for fixed and mixed batch sizes. It remains
  uncalibrated because the CSVs do not record grant-time batch-size histograms.

## Known problems

- **Recovered rounded columns.** The original output with rounded
  `mean_latency` and `jain` is preserved as
  `checkpoint/raw/sweep-v1-7870-rows-ROUNDED-COLUMNS.csv`; the former
  incomplete analysis copy is `results/sweep-v1-incomplete-rounded.csv`.
  The two preserved raw CSV files are checksummed in
  `checkpoint/raw/SHA256SUMS`.
  `results/sweep.csv` now contains the corrected five-seed rerun. The
  validator confirms all 7,870 keys and all 14 integer metrics match, and
  checks finite positive latency and Jain values in `(0,1]`. Full hashes and
  source provenance are in `results/sweep-v1-recovery.md`.
- `checkpoint/raw/sweep-superseded-pre-ride.csv` predates riding. Do not cite it.
- `results/fpga-ecp5-v1-PARTIAL.csv` (superseded by complete results) is superseded by the complete `results/fpga-ecp5-v1.csv`.
- Full-text related-work verification is blocked in this environment:
  `webSearch` and `webFetch` returned HTTP 402, and browser-based PDF reading
  could not be started. No new source-backed novelty claim was added.
- V2's earlier random data-fault test caught 33 of 35 mutations. The current
  combined suite rejects 35/35: directed session tests catch both prior
  survivors in RAM=0 and RAM=1 modes. The old-owner mutant violates the
  open-session directory invariant. The handover mutant violates the
  store-only handover policy; no data corruption has been shown for it.
- V2 progress mutation checks now reject 10 of 10 injected faults with BMC at
  4 cores. The unbounded-hold fault requires HOLD=4/GAP=2 to be observable.
- Historical V2 performance pilot: one seed at 16 cores, before RAM edits;
  do not use it in place of the validated 300-row matrix below.
- V2 4-core layout still misses 1.2 ns, by 0.0033 ns. It drops the measurement
  outputs and V1 layouts do not, so the two are not directly comparable.
- V2 response bound at session 128, 4 cores, 2 banks: Yices timed out at
  200 s on the default two-word line geometry; Z3 and ABC-PDR each timed out
  at 300 s on the minimal one-word geometry. All passed the base case; none
  produced a counterexample. Configurations and logs are archived under
  `checkpoint/formal/v2-session128/`.
- FPGA (ECP5-85k, out-of-context, 3 seeds): all 16 V1 configurations route, but the 16-core directory RIDE variant runs at only 35.55 MHz median and uses 19,781 LUT4s / 3,288 FFs. No design mapped directory/cache storage to BRAM. These results do not meet the 100 MHz requested target.
- `checkpoint/formal/` holds logs of every attempt, including failed
  intermediate invariants. Only `formal/outcomes.txt` is the V1 result.
- `platform/directory/README.md` and older notes may predate the recovered
  fractional metrics; treat `results/sweep-v1-recovery.md` as the provenance
  record for the canonical CSV.

V2 pilot, saturated false sharing, cycles: snooper 5,171, riding 5,789,
session 128/24 4,613. Worst pilot loss against riding: about 3%.

## Finalized after checkpoint

| Job | Last state |
|---|---|
| ECP5 routing of V1 | All 16 design configurations completed, 3 seeds each. See `platform/directory/results/fpga-ecp5-v1.csv`; exact compressed route logs and synthesis logs are in `checkpoint/fpga-ecp5/`. No configuration inferred BRAM. |
| 32-core response bound | Yices passed the base case but timed out during induction after 56:41; ABC-PDR on a minimal geometry timed out at 300 s after frame 9. Neither produced a counterexample. See `checkpoint/formal/b32.log` and `checkpoint/formal/b32-abcpdr/`. |

- The separate `/proto/directory` working tree was not a Git checkout. Its 39
  source, report and data files were byte-compared and archived under
  `checkpoint/proto-directory-snapshot-20270101/`; `SHA256SUMS` verifies the
  copy. Only disposable `__pycache__` and `.pyc` files were excluded. This is
  a WIP snapshot, not a replacement for the canonical V1 or V2 trees.
- The original `/tmp/b32` Yices attempt's generated design, SBY job and text
  metadata are archived under `checkpoint/formal/b32-yices/`; the 300 KB
  `status.sqlite` tool database was omitted because it is not a solver
  checkpoint. The requested `/tmp/fm2.err`, `/tmp/layout.err`, and
  `/tmp/fpga.err` logs were hash-checked against their archived copies in
  `checkpoint/logs/` and already match.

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
- V2 end-to-end response bound at `SESSION=128`, `LINGER=24`, 2 cores, 1 bank
  now passes inductively with Z3 for both `RAM=0` and `RAM=1`. The RAM=1 proof
  completed in 18 s; exact source hashes and text proof artifacts are in
  `checkpoint/formal/v2-session128-p2-ram1/`. A default-geometry P4/two-bank
  Yices proof passed its base case but timed out at 200 s. Minimal one-word
  P4/two-bank proofs passed their base cases but timed out with Z3 after
  300 s and ABC-PDR after 300 s (frame 37). None of the timeouts produced a
  counterexample. The P2 and P4 configurations and logs are archived under
  `checkpoint/formal/v2-session128/`.
- The V2 session sweep generator and integrity validator are in
  `checkpoint/v2-wip/session_sweep.py` and
  `checkpoint/v2-wip/validate_session_sweep.py`. The 12-row smoke test passed.
  A 60-row P2 five-seed subset passed exact matrix validation, all 30
  register/RAM pairs matched every output field, and 10 session-off integer
  rows matched V1. The full 300-row 2–32-core five-seed matrix is now
  complete: exact matrix validation passed, all 150 register/RAM pairs
  matched every output field, and all 50 session-off integer rows matched V1.
  `SESSION=32/LINGER=4` regressed at P2 (cycle ratio 0.664, 95% CI
  0.652–0.676) but improved cycles modestly at P4–P32 (1.037–1.048×).
  `SESSION=128/LINGER=24` improved cycles 1.172× at P2 and 1.424–1.427× at
  P4–P32; mean request latency ratios were 1.363× and 1.861–1.867×,
  respectively. The padded control was unchanged across sessions and had
  zero riders. Both raw rows and the generated analysis are in
  `checkpoint/v2-wip/results/session-sweep-v2-wip.{csv,md}`; the claims remain
  WIP because the workloads are synthetic and session formal coverage is
  incomplete.
- Core-only Nangate45 P4 route at 1.2 ns, with measurement outputs removed:
  V2 default directory achieves 1.195 ns (+0.0050 ns slack); V2 RIDE with
  `SESSION=128`, `LINGER=24` achieves 1.2033 ns (-0.0033 ns slack). Both have
  zero router violations. The session variant's critical path is from the
  bank line register to L1 `req_ready[1]`; the original V1 layout's limiting
  P4/P8 paths instead ended at `ev_dirty`, a measurement-only output. These
  are one-corner comparative routes, not signoff. A matched 45% requested
  utilization sensitivity route worsened both periods: default 1.2439 ns
  (-43.9 ps slack), session 1.2142 ns (-14.2 ps). The current worst paths
  end at the home-bank `left` and `mem` registers. Logs, final DEF and SPEF
  are in `checkpoint/layout-v2-core-only-p4/` and
  `checkpoint/layout-v2-core-only-p4-util45/`.
- The V1 manuscript now has a preliminary abstract, measured false-sharing
  cycle, latency and fairness tables, a scoped related-work section, two
  paired-seed SVG charts, a banked-architecture and grant-time-service
  diagram, Locality-Aware results with explicit scope limits, ordered-RIDE
  and ownership-hold ablations, a V2 line-session protocol diagram, and a
  clearly separated V2 physical implementation table. The analytical model is
  in `research/analytical-model.md`. V2 pilot findings remain in a separate
  WIP section and are not folded into the V1 measurements.
- The completed 7,870-row recovery used an immutable copy of V1 commit
  `4e8c70c`; only the CSV display format in the testbench changed. The
  row-by-row validator passed before the recovered file replaced the active
  analysis dataset. V1 paired-seed analysis and figures have been regenerated.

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
python3 fpga.py --out /tmp/e5 --jobs 1                # reproduce V1 ECP5
python3 formal/run.py --out /tmp/b32 --timeout 7200 --progress --PORTS 32 --SETS 1 --LINE_WORDS 1 --AW 1 --DW 1
# V2: its scripts expect the repository layout, so work in place
cp -r checkpoint/v2-wip /tmp/directory && mkdir -p /tmp/rtl && cp ../rtl/mesi_scalable.sv /tmp/rtl/
cd /tmp/directory
bash verify.sh | diff verify.txt -
python3 mutants.py
python3 formal/run.py --out /tmp/s4 --PORTS 4 --SETS 1 --AW 2 --DW 1 --SESSION 4 --LINGER 2 --progress
```

## Completed extended V1 sweep

- `sweep.py --out /tmp/sweep_final.csv --jobs 2 --seeds 5 --ops 1000`
  completed and produced `results/sweep-v1-extended.csv`: 9,110 rows across
  62 configurations, including 1,240 new keys beyond the corrected V1 base.
- The validator passed exact matrix coverage, no duplicates, valid fractional
  metrics, and byte-identical field values for all 7,870 base rows. Dataset
  SHA-256: `6351eb7888bf2d27d5fdda522e7476ddee8adcf6e110676748bf21f080cc13a4`.
- The analysis is in `results/sweep-v1-extended-analysis.md`; command and
  source hashes are in `results/sweep-v1-extended-provenance.md`.
- The rounded original was preserved in `/tmp/sweep_final.initial-rounded.csv`
  and `checkpoint/raw/` (SHA-256
  `b6d562cee0496249298fe57457dbbe4cdafe5e276f4a77aa1e977c6cf1edc20d`).
- The existing Locality-Aware 1,580-row matrix was validated and intentionally
  not rerun.

## Next steps, in order

1. Expand active-session proofs across 2–32 cores and both RAM modes. The
   P2 `SESSION=128`, `LINGER=24` induction passes with Z3 in both RAM modes.
   P4 Yices/Z3/ABC-PDR attempts using the serial peer-max reduction timed out
   without counterexamples; an exact balanced max-tree rewrite of this proof
   observer now proves P2/RAM=0 with Z3 and P4/RAM=0 at default geometry with
   Yices (70 seconds). It changes no RTL, assumption, rank formula, or
   assertion. Exact inputs and logs are archived in
   `checkpoint/formal/v2-session128-balanced-max/`; a bounded P8 Yices attempt
   passed the base case but timed out during induction at 300 seconds without
   a counterexample. Its exact input and logs are archived; P8 is unproven, and
   P16/P32 have not been attempted with this V2 decomposition. The V1 P32
   Yices and minimal
   ABC-PDR and capped Z3 attempts also time out without counterexamples; the
   Z3 base case passed but induction reached its 300-second limit at step 0.
   The exact input, job configuration, and logs are archived in
   `checkpoint/formal/b32-z3-300/`. Do not repeat the same solver run without
   changing the proof decomposition; inspect the rank invariant and obligations
   first. Structurally, each per-core bound reads a home-bank `f_busy`, whose
   contested-bank branch takes a max over pending cores' `f_wait` values. This
   wide coupling is a proof-slicing hypothesis, not a confirmed timeout cause.
   A focused core-0 pilot kept the other local assertions but still timed out
   at step 0 after 120 seconds; its generated input and logs are in
   `checkpoint/formal/b32-focus-core0-120/`. This slice did not demonstrate
   that assertion count was the primary bottleneck. A proof-only
   `--progress-balanced-peer-max` rewrite then replaced the serial peer-wait
   maximum with an exact balanced max tree; it changed neither the RTL,
   assumptions, rank formula nor property. P2/P4 passed with Z3 in about 3/24
   seconds; P8/P16 passed with Yices in 19/143 seconds. P8 Z3 passed the base
   case but timed out in induction at 120 seconds. Inputs and logs are in
   `checkpoint/formal/b32-balanced-peer-max/`; rejected bound/countdown/slicing
   pilots are in `checkpoint/formal/proof-decomposition-rejected/`. The
   bounded P32 Yices run passed its base case but timed out during induction
   at step 0 after 300 seconds, without a counterexample; its exact input and
    logs are archived. A separate V2 WIP balanced-max ABC-PDR attempt with
    SESSION=128/LINGER=24 timed out at 300 seconds in frame 8, also without a
    proof or counterexample; its exact input and logs are in
     `checkpoint/formal/v2-rider-select-p32-abcpdr/`. A separate V2 P32 Yices
     run with the same balanced-max property passed its depth-2 base case, then
     timed out during induction at 300 seconds without a counterexample; its
     exact SMT2 input and logs are in
      `checkpoint/formal/v2-rider-select-p32-yices/`. A third V2 P32
      balanced-max Z3 run passed its depth-2 base case, then timed out during
      induction at 300 seconds without a counterexample; its exact input and
      logs are in
      `checkpoint/formal/v2-rider-select-p32-z3-attempt-2-20270101/`. None of
      the V2 P32 attempts proves liveness; do not infer it from smaller-core
      proofs.
   Do not infer it from the smaller-core proofs.
 2. The matched P8/P16 core-only Nangate45 batch completed at 1.2 ns and 55%
    requested utilization. Setup slack for P8 baseline, P8 RIDE/session, P16
    baseline, and P16 RIDE/session is -187.1, -576.6, -651.0, and -795.0 ps;
    all final artifacts are archived under
    `checkpoint/layout-v2-core-only-p8p16/`. The P8 comparison changes both
    `RIDE` and session settings, so it is not a session-only ablation. P8
    critical endpoints map from bank 2's `left[1]` to bank 3's `mem[3][1]`,
    and from core 1's `out_left[1]` to `req_ready[1]`; intermediate logic is
    generic. The P16 baseline endpoint is `g_bank[2].bank.mem[3][8]`; its
    startpoint remains generic. The P16 RIDE/session critical path is the
    reset-to-ready I/O path `rst` → `req_ready[6]`, including a reset fanout
    of 480 and L1 arbitration logic; it is not the data-merge path. Earlier
    partial logs remain alongside final outputs for provenance. Analyze this
     path before any new route run; all four miss the 1.2 ns target. A
     Boolean-equivalent L1 ready-path factoring candidate moves reset gating
     to the outputs; an exhaustive 128-combination predicate check passed.
     The 207-case canonical simulation output matched `verify.txt` exactly,
     and the canonical RTL passed the P2 Z3 progress induction. The physical
      driver reads its RTL from `checkpoint/v2-wip/`; the same factor is now
      applied there. The first route used the unmodified WIP copy and stopped
      after synthesis, before any routed result. The WIP simulation replay
      matched `verify.txt` exactly, and a P2 SESSION=128/LINGER=24 Z3 progress
      proof passed; its input and logs are archived under
      `checkpoint/formal/v2-wip-readyfactor-p2/`.
       A corrected route process was previously lost when the sandbox
       restarted; no process or `/tmp` output survived, and it produced no
       usable timing result. A later clean rerun completed and is archived
       under `checkpoint/layout-v2-readyfactor-p16/`, including final
       DEF/SPEF, synthesized/final netlists, route guide, logs, and checksums.
       At the same 1.2 ns target, it measured -863.8 ps setup slack, +17.6 ps
       hold slack, 51,766 µm² area, 776,764 µm routed wire, and zero final
       detailed-route violations. The prior P16 RIDE/session result was
       -795.0 ps setup slack, +39.9 ps hold slack, 51,419 µm², and 770,368 µm.
       The ready-factor candidate therefore worsened setup slack by 68.8 ps,
       area by 347 µm², and routed wire by 6,396 µm. Its critical path moved
       from `rst` to `req_ready[6]` to an internal path from
       `g_core[4].l1.out_line[2]` to `g_core[0].l1.out_line[0]`; do not treat
       this candidate as a timing improvement. The route is one-corner,
       vectorless, and not signoff. Its exact command and source hashes are in
       the archive README. The stopped wrong-source attempt remains preserved
       in `checkpoint/layout-v2-readyfactor-aborted-wip-source/`; it contains
       no valid routed timing result. The WIP regression source list points to
       `../../../rtl/mesi_scalable.sv`. The pre-fix CI failure was a stale
       `hit-during-probe` mutation anchor; the focused mutant is now detected in
        both source trees. Both replay checks passed on route-results head
        `927337a`; each subsequent research-branch push triggers fresh checks.
         The earlier mapped P16 critical path ran from
         `g_core[4].l1.out_line[2]` through bank 3 line comparison and
         closed/rider eligibility to `g_core[0].l1.out_line[0]`. The WIP
         one-hot rider-selector rewrite preserves lowest-index priority. Its
         P2 Z3 and P4 Yices progress proofs pass; 207 replay cases match
         `verify.txt`, and the corrected mutation suite detects 35/35 injected
         faults. These are not equivalence proofs. The stale handover-test
         anchor and log remain preserved; the corrected test targets
         `selected_getm`.
         The same-source P16 route is now reproduced with persistent final
         artifacts in `checkpoint/layout-v2-rider-select-p16/reproduced-route-20270101/`.
         It exited 0, and the final detailed router reported zero violations.
         Setup WNS is -0.732391 ns and hold WNS +0.032115 ns against 1.2 ns.
         The worst path is `g_bank[3].bank.line[2]` to `req_ready[1]`, with
         1.6924 ns data arrival and 0.9600 ns required time. The slack-adjusted
         period is 1.932391 ns (517.5 MHz derived), so the target is still
         missed. Area is 53,432 µm² at 66% utilization; routed wire is
         836,304 µm; vectorless total power is 44.99636 mW. Compared with the
         prior P16 RIDE/session result, setup slack improves 62.6 ps, while
         area increases 2,013 µm² and wire increases 65,936 µm. The complete
         route log, final DEF/SPEF/netlists, summary, empty DRC report, and
         checksums are archived. This one-corner vectorless flow is not
         signoff. The isolated grant-ready rewrite has now completed a matched
         route with exit_code=0 and zero final DRT violations. Its summary
         matches the one-hot baseline row: -732.4 ps setup, +32.1 ps hold,
         1.9324 ns achieved period (517.5 MHz derived), 53,432 um2, 836,304 um
         routed wire, and 43.7690 / 1.2274 mW vectorless dynamic/leakage. It
         still misses 1.2 ns by 732.4 ps and is physically neutral: final DEF,
         netlists, guide, and DRC match; SPEF differs only in its generated
         DATE header. Full outputs and SHA-256 manifest are in the
         [candidate archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-grant-ready-20270101/platform/directory/checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/README.md).
         Continue with a distinct optimization on the measured line-match,
         eligibility, and rider cone; do not describe zero DRT as LVS or
         foundry signoff.
          A registered line-bit2 predecode candidate passed the 207-case replay
          and focused invariant proof. Its first routed attempt's temporary
          output was lost; only placement and progress snapshots survived, so
          those intermediate violation counts are not final DRC evidence. After
          confirming no OpenROAD process remained, one replacement route wrote
          to a persistent output directory and exited with code 0. The completed
          archive, exact command, logs, final DEF/SPEF/netlists, empty DRC report,
          summary, and SHA-256 manifest are on the isolated
          [predecode branch](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-line-bit2-predecode-20270101/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-predecode-rerun-20270102/README.md).
          Final detailed routing reported zero violations. Setup WNS is
          -0.795885 ns, hold WNS +0.020135 ns, area 53,446 um2, utilization
          66%, routed wire 823,868 um, vias 291,406, and vectorless total power
          44.99471 mW. The slack-adjusted period is 1.995885 ns (501.031 MHz
          derived), missing 1.2 ns by 795.885 ps. The actual critical path is
          `g_core[10].l1.out_line[3]` to `g_core[7].l1.cache[0][6]`; this is
           63.5 ps worse than the same-source P16 reproduction. The predecode
           changed the critical path but did not close timing. These one-corner,
           vectorless results are not signoff.
          Exact reproduction command:
          `python3 platform/directory/checkpoint/v2-wip/layout.py --pdk /opt/pdk --openroad /opt/or/usr/bin/openroad --out /mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-predecode-rerun-20270102 --jobs 1 --threads 1 --ports 16 --period 1.2 --util 55 --core-only --only directory_session_p16`.
           A follow-on static per-set/per-word cache-write candidate started
           from the predecode parent and changed only `dir_l1.sv`. The
           byte-identical 207-case replay, RAM=0/1 directed session mutations,
           35/35 data/policy mutants, and 10/10 progress mutants passed before
           routing. The isolated source commit is `7bb674f`; its full route
           exited 0, finished with zero final DRT violations, and has an empty
           DRC report. Final metrics are setup WNS -0.662593 ns, hold
           +0.016466 ns, 1.862593 ns slack-adjusted period (536.886 MHz
           derived), 53,079 um2 at 66% reported utilization, 800,364 um routed
           wire, 301,770 vias, and vectorless dynamic/leakage/total power
           44.11605/1.229590/45.34564 mW. It misses the 1.2 ns target by
           662.593 ps; these one-corner vectorless estimates are not signoff.
           The measured setup path is `g_core[1].l1.out_line[2]` (flop
           `_56098_`) to `req_ready[10]`, with 1.6226 ns data arrival and
           0.9600 ns required time. Against the paired predecode-only parent,
           setup improves 133.292 ps, area drops 367 um2, and wire drops
           23,504 um; hold slack drops 3.669 ps, vias increase 10,364, and
           total power increases 0.35093 mW. The predecode and static-write
           commits are both present in this candidate, so comparison to the
           older one-hot-only route is context, not a single-change
           attribution. Full DEF/SPEF/netlists/logs/summary/source hashes and
           SHA-256 manifest are on the isolated
           [static-write branch](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-l1-static-write-20270102/platform/directory/checkpoint/v2-wip-l1-static-write-p16-20270102/final-route-20270102/README.md).
            A direct full-line-match follow-up removed the registered bank-side
            line-bit2 predecode while retaining static per-set/per-word L1
            writes. The isolated route completed with wrapper exit 0 and zero
            final DRT violations; its empty DRC report is not foundry DRC, LVS,
            or signoff. Setup WNS is -0.667655 ns, hold WNS +0.045698 ns, area
            53,025 um2, reported utilization 66%, routed wire 811,777 um, vias
            302,612, and vectorless dynamic/leakage/total power
            44.04357/1.233781/45.27736 mW. Its critical path is
            `g_bank[0].bank.line[2]` to `req_ready[1]`, with 1.6277 ns arrival
            and 0.9600 ns required. The slack-adjusted period is 1.867655 ns
            (535.431 MHz derived), missing 1.2 ns by 667.655 ps. Against the
            paired static-write route, setup is 5.062 ps worse; hold improves
            29.231 ps, area falls 54 um2, wire rises 11,413 um, vias rise 842,
            and vectorless total power falls 0.06828 mW. This does not improve
            timing. Final DEF/SPEF/netlists/logs/summary/source lock and SHA-256
            manifest are on the isolated
            [direct-match branch](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-direct-line-match-20270102/platform/directory/checkpoint/v2-wip-direct-line-match-p16-20270102/final-route-20270102/README.md);
            earlier staged log snapshots remain labeled intermediate.
            The priority-factor follow-up is complete on
            `experiment/p16-rider-priority-factor-20270102`. Replay, directed
            session/data/policy mutations, 10/10 progress mutations, and
            524,280 selector-equivalence cases passed. The matched P16 route
            exited 0 with zero final detailed-route violations. Setup/hold WNS
            are -0.837983/+0.023898 ns; area is 53,326 um2, wire 873,416 um,
            vias 315,997, and vectorless total power 46.00697 mW. Its path is
            `g_core[0].l1.out_line[2]` to `g_core[6].l1.out_type[0]`; it misses
            1.2 ns by 837.983 ps and setup is 170.328 ps worse than
            direct-line-match. The slack-adjusted period is 2.037983 ns
            (490.681 MHz derived). Final DEF/SPEF/netlists, route guide/logs,
            synthesis log, source lock, command, exit status, summary, and
            checksums are in the
            [final archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-rider-priority-factor-20270102/platform/directory/checkpoint/v2-wip-priority-factor-p16-20270102/final-route-20270102/README.md).
            The empty DRC report is not foundry DRC, LVS, or signoff. All
            interim route snapshots remain labeled intermediate. The isolated
            `experiment/p16-bank-local-tag-match-20270102` candidate passed
            canonical replay, all mutation suites, a P4/BANKS4 Yices progress
            proof, and exhaustive comparator-equivalence checks. Its matched
            P16 route exited 0 with zero final detailed-route violations.
            Setup/hold WNS are -0.664733/+0.038775 ns; area is 53,519 um2,
            wire 832,559 um, vias 309,012, and vectorless total power
            45.708590 mW. Its path is `g_core[1].l1.out_line[2]` to
            `g_bank[0].bank.mem[3][14]`; it misses the 1.2 ns target by
            664.733 ps. Setup improves by 173.250 ps over priority-factor but
            only 2.922 ps over direct-line-match. The final DEF/SPEF, netlists,
            route guide/logs, summary, source lock, exit status, and SHA-256
            manifest are in the
            [verified final archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-bank-local-tag-match-20270102/platform/directory/checkpoint/v2-wip-bank-local-tag-match-p16-20270102/final-route-20270102/README.md).
            This is not timing closure or foundry signoff.
            Verify both replay checks against the latest pushed research head;
            do not carry forward CI results from an older commit.
        The earlier highest-index variant changed 50 workload outputs despite
        all assertions passing; its source, full output, reference, and diff are
        archived under
        `checkpoint/v2-wip-rider-select-p16/rejected-highest-index/`.
    Summary output `/tmp/v2-layout-core-p8p16.csv` is archived as
    `checkpoint/layout-v2-core-only-p8p16/summary.csv`; per-design
    logs/artifacts were under `/tmp/v2-layout-core-p8p16/`, and stderr was
    `/tmp/v2-layout-core-p8p16.stderr`. Command:
   `python3 platform/directory/checkpoint/v2-wip/layout.py --pdk /opt/pdk --openroad /opt/or/usr/bin/openroad --out /tmp/v2-layout-core-p8p16 --jobs 1 --threads 1 --ports 8 16 --period 1.2 --util 55 --core-only --only directory_p8 directory_session_p8 directory_p16 directory_session_p16`.
    No duplicate route is needed.
3. Record grant-time rider-batch sizes and bank waiting time before fitting
   the analytical model. Complete the full-text related-work review before
   making any priority claim; the latest review attempt is blocked as noted
   above. Continue manuscript edits as evidence supports.
4. Keep V3 ideas isolated until the V2 design and evidence are frozen.

`checkpoint/scripts/` holds the one-off scripts from `/tmp`. They contain
absolute sandbox paths and are kept as a record.
