# V1 sweep metric recovery

`results/sweep.csv` is a corrected replay of the V1 five-seed experiment
matrix. It contains 7,870 rows and restores fractional `mean_latency` and
Jain fairness values lost when the original formatter emitted those fields as
integers. The earlier processed copy is preserved as
`results/sweep-v1-incomplete-rounded.csv`; the original rounded output remains
unchanged at `checkpoint/raw/sweep-v1-7870-rows-ROUNDED-COLUMNS.csv`.

## Reproduction

The immutable V1 source snapshot was commit
`4e8c70c45b6fae213fe71abcc08123479344b6cd`. The protocol RTL was byte-identical
to that revision. The only edit in the temporary source tree changed the CSV
format specifiers in `tb_arch.sv`; the original `sweep.py` and design sources
were not changed.

```bash
cd /tmp/v1-recovery/directory
python3 sweep.py --jobs 3 --out /tmp/sweep_recovered.csv --seeds 5 --ops 1000

cd /mesi/platform/directory
python3 validate_sweep_recovery.py \
  --original checkpoint/raw/sweep-v1-7870-rows-ROUNDED-COLUMNS.csv \
  --recovered /tmp/sweep_recovered.csv
cp /tmp/sweep_recovered.csv results/sweep.csv
python3 validate_sweep_recovery.py \
  --original checkpoint/raw/sweep-v1-7870-rows-ROUNDED-COLUMNS.csv \
  --recovered results/sweep.csv
python3 analyze.py --no-figures
```

The run completed in 25:49 wall-clock time on Verilator 5.032. It planned the
same 7,870 configuration/seed keys as the preserved raw sweep. The validator
passed all 7,870 keys: all 14 integer metric columns match exactly; every
recovered mean latency is finite and positive; every Jain value is finite and
in `(0, 1]`. Tables and chart data were regenerated from the recovered file.

## Hashes

| File | SHA-256 |
|---|---|
| Original rounded raw CSV | `b6d562cee0496249298fe57457dbbe4cdafe5e276f4a77aa1e977c6cf1edc20d` |
| Preserved incomplete analysis CSV | `e2ef3f01508f09709aae22807b5c0b2e9f3cf6f22c8921d3c34683324bef2153` |
| Corrected `results/sweep.csv` | `5f31438a89e73733e86eb3839fbc9af5ff9503825ba76c996456ae11485ee4e6` |

## Immutable input file hashes

These hashes identify the sources used for the recovery. `tb_arch.sv` is the
sole file whose content was corrected in the temporary V1 snapshot.

| File | SHA-256 |
|---|---|
| `dir_l1.sv` | `a312f043b32157b8ba3265b21adf164250c11c76db7f398bcc49904018fdf946` |
| `dir_bank.sv` | `62329838016b0b47d08d3c45a57a81be63b8516b5039ee6d595f70b030eaab29` |
| `mesi_directory.sv` | `cc8376339af81c05dbb119ad061ff96cfb0b57778c12144117e31c29976283d5` |
| `mesi_snoop_parallel.sv` | `0120f78121840e641141ff4ee22217061e10ce8e169ab5937c23e617e25df7e8` |
| corrected `tb_arch.sv` | `ff65eb48b588d944555499d0a97c0d061abf3d515f0800fd3c91852ae8fdfde5` |
| V1 `sweep.py` | `105ec5da2a3f25526e799f63d96ae9aca79ce328a0e680008d2e9aa2d4ec8428` |
| `../rtl/mesi_scalable.sv` | `60e1c1ec426fbdf6865d04819c80f64431d2a56effa7ec91b781a2102ddd939c` |

Do not use the preserved `sweep-v1-incomplete-rounded.csv` for latency or
fairness summaries. Do not overwrite the original raw CSV.
