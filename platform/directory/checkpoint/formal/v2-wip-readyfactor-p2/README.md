# V2 reset-factor progress proof: P2, SESSION=128, RAM=1

This Z3/SymbiYosys run checks the V2 end-to-end progress assertions for one
small configuration using the same WIP L1 source consumed by the physical
flow. It passed base case and temporal induction; it does not establish
progress for larger core counts or different parameter values.

## Command and result

```bash
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-wip-p2-readyfactor --timeout 120 --progress \
  --solver z3 --PORTS 2 --BANKS 1 --SETS 2 --LINE_WORDS 2 \
  --AW 3 --DW 2 --SESSION 128 --LINGER 24 --RAM 1
```

The runner returned `OK smtbmc z3 prove progress`. The proof artifacts and
textual solver inputs are preserved here; `status.sqlite` was excluded because
it is only a tool status database. `SHA256SUMS` covers the archive.

## Source and tools

The run used branch commit `3ec9839cf997445b26058c13699868655895590c`.
Source hashes at proof time:

| Source | SHA-256 |
|---|---|
| `formal/run.py` | `a80cd9fd3567470d89322125bdb9075e6f99f25b3521a24ae4f41d1be0bfe82c` |
| `formal/progress.svh` | `23507713b41825933d560e768b355671d0f87025f9a99b6063ca353d98bc559c` |
| `formal/top.svh` | `b3dc5ef81fbe18b534d02d5b1597fc383a8e1957432d797990039d8999e00699` |
| `formal/l1.svh` | `c742e9b3ac59def29abf8ea43da34eb95099905c81738c4d608835a93016a34d` |
| `formal/bank.svh` | `2819ef8bad7f8c8508a6618f4063b41cfcf89e4fc0ec7b75b7ae962f59d4da26` |
| `dir_l1.sv` | `b8418b71ada85532a87fd20c25b9b22ed0527ad08f198d9538467837608d354c` |
| `dir_bank.sv` | `d2da8207fffff11f4b3414901da92a27f5556c3f60d5f82e79dbb3b174d52c83` |
| `mesi_directory.sv` | `eff3a3979e2996675086ff08f19ca079dccb9232650faacd3908c7121807355f` |

Tool versions: Z3 4.13.3, SymbiYosys 0.52, Yosys 0.52.
