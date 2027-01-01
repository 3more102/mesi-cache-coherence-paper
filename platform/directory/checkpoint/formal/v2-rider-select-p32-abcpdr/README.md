# WIP V2 P32 balanced-max ABC-PDR attempt

## Result

This run is **inconclusive**. SBY reached its 300-second timeout while ABC-PDR
was exploring frame 8. It returned no proof status and produced no
counterexample. This is not a liveness proof.

The run targets the V2 WIP RTL with `PORTS=32`, `SESSION=128`, `LINGER=24`,
`RIDE=3`, one bank, and the exact balanced peer-wait maximum instrumentation.
The candidate RTL source SHA-256 is
`7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b`.
The run was pinned to one CPU at lower priority and had a 3 GiB virtual-memory
limit so it would not interfere with the active P16 route.

## Preserved evidence

- `design.sv` and `job.sby` preserve the generated proof input and configuration.
- `sby.log`, `logfile.txt`, and `abc-pdr-engine.log` preserve the full SBY and
  engine logs.
- `abc-input.aig`, `abc-input.aim`, and `abc-input.log` preserve the AIG input
  passed to ABC-PDR.
- `timeout.marker`, `sby-status.txt`, and `run-exit-status.txt` preserve the
  timeout outcome.
- Large Yosys intermediate databases and the generated SQLite status database
  were omitted; the design and AIG input can be regenerated from the command
  below.

## Reproduction

From the repository root, use a fresh output directory:

```sh
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-rider-select-p32-abcpdr \
  --timeout 300 --progress --progress-balanced-peer-max \
  --engine abc-pdr \
  --PORTS 32 --BANKS 1 --SETS 1 --LINE_WORDS 1 --AW 1 --DW 1 \
  --SESSION 128 --LINGER 24
```

The result does not resolve the existing P32 liveness gap. The prior Yices
attempts and their logs remain in their separate checkpoints.

## Source hashes

```text
f2c4a97bbc4eddb2902f35f393290d3dcd4d51a76f2bd4632faa55d46ca47825  platform/directory/checkpoint/v2-wip/formal/run.py
23507713b41825933d560e768b355671d0f87025f9a99b6063ca353d98bc559c  platform/directory/checkpoint/v2-wip/formal/progress.svh
7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b  platform/directory/checkpoint/v2-wip/dir_bank.sv
b8418b71ada85532a87fd20c25b9b22ed0527ad08f198d9538467837608d354c  platform/directory/checkpoint/v2-wip/dir_l1.sv
eff3a3979e2996675086ff08f19ca079dccb9232650faacd3908c7121807355f  platform/directory/checkpoint/v2-wip/mesi_directory.sv
```
