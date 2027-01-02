# V2 bounded-response proof using balanced peer maximum

This is a proof-structure experiment for the existing V2 `SESSION=128`,
`LINGER=24`, `RIDE=3` response property. It does not change RTL, reset
assumptions, rank arithmetic, or assertions. The serial loop that computes the
maximum pending-peer wait is replaced by an exact balanced binary max tree.

## Results

| Ports | Solver | Geometry | Limit | Result |
|---:|---|---|---:|---|
| 2 | Z3 | Minimal, one bank, RAM=0 | 60 s | PASS, base case and induction, 11 s |
| 4 | Yices | Default, two banks, RAM=0 | 300 s | PASS, base case and induction, 70 s |
| 8 | Yices | Default datapath, two banks, RAM=0 | 300 s | Base case PASS; induction timed out, no counterexample |

These prove only their fixed parameterizations.

### P2 reproduction

Command, run from the repository root:

```sh
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-balanced-max-p2-z3 --timeout 60 \
  --progress --progress-balanced-peer-max --solver z3 \
  --PORTS 2 --BANKS 1 --LINE_WORDS 1 --SETS 1 --AW 1 --DW 1 \
  --HOP 1 --MEM_CYCLES 0 --SESSION 128 --LINGER 24 --RIDE 3 --RAM 0
```

Z3 passed the base case and temporal induction in 11 seconds. The generated
`design.sv`, SBY job, and complete logs are preserved in `p2-z3/`.

### P4 reproduction

```sh
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-balanced-max-p4-yices --timeout 300 \
  --progress --progress-balanced-peer-max --solver yices \
  --PORTS 4 --BANKS 2 --SESSION 128 --LINGER 24 --RIDE 3 --RAM 0
```

Unspecified options use runner defaults, including two words per line,
`HOP=2`, and `MEM_CYCLES=8`. Yices passed the base case and induction in 70
seconds. The exact generated input and logs are in `p4-yices-defaults/`.

### P8 attempt

```sh
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-balanced-max-p8-yices --timeout 300 \
  --progress --progress-balanced-peer-max --solver yices \
  --PORTS 8 --BANKS 2 --SESSION 128 --LINGER 24 --RIDE 3 --RAM 0
```

The base case passed; induction timed out at step 0 after 300 seconds without
a counterexample. The exact input and logs are in `p8-yices-timeout/`. This is
inconclusive and does not prove P8.

## Source hashes

The run used these V2 work-in-progress sources:

```text
c8e4eb7f6262bf28de667da12c20428980cd3729a4ca56ded419ed46bbb8111b  proof-runner-source.py (exact runner used for these runs)
23507713b41825933d560e768b355671d0f87025f9a99b6063ca353d98bc559c  platform/directory/checkpoint/v2-wip/formal/progress.svh
b3dc5ef81fbe18b534d02d5b1597fc383a8e1957432d797990039d8999e00699  platform/directory/checkpoint/v2-wip/formal/top.svh
c742e9b3ac59def29abf8ea43da34eb95099905c81738c4d608835a93016a34d  platform/directory/checkpoint/v2-wip/formal/l1.svh
2819ef8bad7f8c8508a6618f4063b41cfcf89e4fc0ec7b75b7ae962f59d4da26  platform/directory/checkpoint/v2-wip/formal/bank.svh
b8418b71ada85532a87fd20c25b9b22ed0527ad08f198d9538467837608d354c  platform/directory/checkpoint/v2-wip/dir_l1.sv
d2da8207fffff11f4b3414901da92a27f5556c3f60d5f82e79dbb3b174d52c83  platform/directory/checkpoint/v2-wip/dir_bank.sv
eff3a3979e2996675086ff08f19ca079dccb9232650faacd3908c7121807355f  platform/directory/checkpoint/v2-wip/mesi_directory.sv
```

The balanced reduction only rewrites a proof observer. Pads to the next
power-of-two port count use zero leaves, and each real leaf uses zero when its
peer is not pending, preserving the original maximum exactly. P8 timed out;
P16/P32 have not been tried with this V2 transformation.
