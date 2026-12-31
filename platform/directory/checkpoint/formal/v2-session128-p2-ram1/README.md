# V2 response-bound proof: P2, SESSION=128, RAM=1

This is an inductive Z3 proof for the V2 progress assertions at one fixed
configuration. It complements the separately archived P2 `RAM=0` proof; it
does not establish a result for larger core counts or other parameters.

## Command and outcome

```bash
python3 formal/run.py --out /tmp/v2-session128-p2-ram1 --timeout 300 \
  --progress --PORTS 2 --BANKS 1 --SESSION 128 --LINGER 24 \
  --RAM 1 --solver z3
```

SBY reported successful base case and temporal induction in 18 seconds.
`sby.log`, `design.sv`, `job.sby`, and text elaboration/solver artifacts are
preserved here. The generated `status.sqlite` was excluded as a tool status
database, not a reusable solver checkpoint. `SHA256SUMS` covers the archived
files.

Parameters not shown above were the `formal/run.py` defaults:
`LINE_WORDS=2`, `SETS=2`, `AW=3`, `DW=2`, `HOP=1`, `MEM_CYCLES=0`,
`GRAIN=1`, `PROTOCOL=1`, `HOLD=0`, `GAP=0`, `RIDE=3`, `ORDERED=0`,
`SESSION=128`, `LINGER=24`, and `RAM=1`.

## Source and tools

The run used branch commit `0d20f9ff9efafd345e12f8ea372869326145f631`.
The exact sources are the V2 WIP files under
`platform/directory/checkpoint/v2-wip/`; their hashes at run time are:

| Source | SHA-256 |
|---|---|
| `formal/run.py` | `a80cd9fd3567470d89322125bdb9075e6f99f25b3521a24ae4f41d1be0bfe82c` |
| `formal/progress.svh` | `23507713b41825933d560e768b355671d0f87025f9a99b6063ca353d98bc559c` |
| `formal/top.svh` | `b3dc5ef81fbe18b534d02d5b1597fc383a8e1957432d797990039d8999e00699` |
| `formal/l1.svh` | `c742e9b3ac59def29abf8ea43da34eb95099905c81738c4d608835a93016a34d` |
| `formal/bank.svh` | `2819ef8bad7f8c8508a6618f4063b41cfcf89e4fc0ec7b75b7ae962f59d4da26` |
| `dir_l1.sv` | `21ca64864095fcc779ee5feb52e2e9d2087323048f89b043e3a354661d04ae16` |
| `dir_bank.sv` | `d2da8207fffff11f4b3414901da92a27f5556c3f60d5f82e79dbb3b174d52c83` |
| `mesi_directory.sv` | `eff3a3979e2996675086ff08f19ca079dccb9232650faacd3908c7121807355f` |

Tool versions: Z3 4.13.3, SymbiYosys 0.52, Yosys 0.52.
