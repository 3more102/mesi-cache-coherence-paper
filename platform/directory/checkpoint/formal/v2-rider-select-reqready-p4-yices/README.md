# P4 Yices attempt for the grant-to-ready RTL candidate

## Result

This candidate proof is **inconclusive**. For the fixed P4, two-bank
configuration below, Yices passed the depth-2 base case, then timed out during
induction at 300 seconds without a counterexample. It does not prove the
candidate's bounded-response property.

The candidate changes only the `gr_valid` riding arm in
`checkpoint/v2-wip/dir_bank.sv` from `riding ? ride_bit` to `riding ? pick`.
The earlier P4 proof for the unmodified WIP RTL remains archived separately;
this attempt does not establish an inductive proof for the candidate.

## Preserved evidence

- `design.sv` and `job.sby` preserve the generated formal input and settings.
- `design_smt2.smt2` is the exact Yices input.
- `sby.log`, `logfile.txt`, `basecase.log`, and `induction.log` preserve SBY
  and engine output.
- `timeout.marker`, `sby-status.txt`, and `run-exit-status.txt` preserve the
  timeout status.
- Large Yosys intermediate databases and SQLite status data were omitted.

## Reproduction

From the repository root, use a fresh output directory:

```sh
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-rider-select-reqready-p4-yices \
  --timeout 300 --progress --progress-balanced-peer-max --solver yices \
  --PORTS 4 --BANKS 2 --SESSION 128 --LINGER 24 --RIDE 3 --RAM 0
```

The runner defaults for this command are `LINE_WORDS=2`, `SETS=2`, `AW=3`,
`DW=2`, `HOP=1`, and `MEM_CYCLES=0`.

## Source hashes

```text
f2c4a97bbc4eddb2902f35f393290d3dcd4d51a76f2bd4632faa55d46ca47825  platform/directory/checkpoint/v2-wip/formal/run.py
23507713b41825933d560e768b355671d0f87025f9a99b6063ca353d98bc559c  platform/directory/checkpoint/v2-wip/formal/progress.svh
b5865ea601ddc0628d764a4580720c40a0e9d50111d4d74770f7eef8c55c6b71  platform/directory/checkpoint/v2-wip/dir_bank.sv
b8418b71ada85532a87fd20c25b9b22ed0527ad08f198d9538467837608d354c  platform/directory/checkpoint/v2-wip/dir_l1.sv
eff3a3979e2996675086ff08f19ca079dccb9232650faacd3908c7121807355f  platform/directory/checkpoint/v2-wip/mesi_directory.sv
```
