# V2 P32 balanced-max Yices attempt

## Result

This run is **inconclusive**. With `PORTS=32`, `SESSION=128`,
`LINGER=24`, `RIDE=3`, and one bank, Yices passed the depth-2 base case.
Temporal induction timed out at 300 seconds without a proof or counterexample.
This does not prove P32 liveness.

The proof uses the exact balanced peer-wait maximum instrumentation and the
pre-optimization WIP RTL at source hash
`7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b`.
It is distinct from the ABC-PDR attempt in the sibling archive.

## Preserved evidence

- `design.sv` and `job.sby` are the generated formal input and SBY settings.
- `design_smt2.smt2` is the exact solver input; `design_smt2.log` records its
  generation.
- `sby.log`, `logfile.txt`, `basecase.log`, and `induction.log` preserve the
  SBY and engine output.
- `timeout.marker`, `sby-status.txt`, and `run-exit-status.txt` preserve the
  timeout result.
- Large Yosys intermediate databases, XML metadata, and the SQLite status
  database were omitted.

## Reproduction

From the repository root, use a fresh output directory:

```sh
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-rider-select-p32-yices \
  --timeout 300 --progress --progress-balanced-peer-max \
  --engine smtbmc --solver yices \
  --PORTS 32 --BANKS 1 --SETS 1 --LINE_WORDS 1 --AW 1 --DW 1 \
  --SESSION 128 --LINGER 24
```

## Source hashes

```text
f2c4a97bbc4eddb2902f35f393290d3dcd4d51a76f2bd4632faa55d46ca47825  platform/directory/checkpoint/v2-wip/formal/run.py
23507713b41825933d560e768b355671d0f87025f9a99b6063ca353d98bc559c  platform/directory/checkpoint/v2-wip/formal/progress.svh
7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b  platform/directory/checkpoint/v2-wip/dir_bank.sv
b8418b71ada85532a87fd20c25b9b22ed0527ad08f198d9538467837608d354c  platform/directory/checkpoint/v2-wip/dir_l1.sv
eff3a3979e2996675086ff08f19ca079dccb9232650faacd3908c7121807355f  platform/directory/checkpoint/v2-wip/mesi_directory.sv
```
