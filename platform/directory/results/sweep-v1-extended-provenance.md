# Extended V1 sweep provenance

The extended output contains the existing corrected V1 sweep plus the extra
ordered-RIDE and hold-plus-RIDE configurations. The canonical 7,870-row
`sweep.csv` was not replaced.

## Execution

```bash
python3 sweep.py --out /tmp/sweep_final.csv --jobs 2 --seeds 5 --ops 1000
python3 validate_extended_sweep.py --csv results/sweep-v1-extended.csv
python3 analyze_extended_sweep.py --csv results/sweep-v1-extended.csv
```

The resumable output was seeded from corrected `results/sweep.csv`; the run
added only the 1,240 keys not already present. It completed with 9,110 rows
across 62 configurations. The integrity validator passed exact planned-key
coverage, found no duplicate keys, checked finite positive mean latency and
valid Jain values, and verified that every field in all 7,870 corrected base
rows is byte-for-byte unchanged. The original rounded raw data remains
preserved and labeled; no earlier evidence was overwritten.

## SHA-256

| Artifact | SHA-256 |
|---|---|
| Extended 9,110-row CSV | `6351eb7888bf2d27d5fdda522e7476ddee8adcf6e110676748bf21f080cc13a4` |
| Corrected 7,870-row base CSV | `5f31438a89e73733e86eb3839fbc9af5ff9503825ba76c996456ae11485ee4e6` |
| Original rounded 7,870-row CSV | `b6d562cee0496249298fe57457dbbe4cdafe5e276f4a77aa1e977c6cf1edc20d` |
| Extended paired analysis | `1952ab2f8ecff69ec518d4cee0a110917ecc7f7f7b557d0b7c1255b50a61d596` |
| `sweep.py` | `aca9da6f20d97c940d6626e02fb95ab54a226f41cd46c89868f8df7bfffe8bfa` |

## Measurement inputs

The V1 RTL is from commit `4e8c70c45b6fae213fe71abcc08123479344b6cd`. The
measurement sources below are the exact files used by `sweep.py`; their hashes
are recorded so future changes cannot silently redefine this result.

| Source | SHA-256 |
|---|---|
| `dir_l1.sv` | `a312f043b32157b8ba3265b21adf164250c11c76db7f398bcc49904018fdf946` |
| `dir_bank.sv` | `62329838016b0b47d08d3c45a57a81be63b8516b5039ee6d595f70b030eaab29` |
| `mesi_directory.sv` | `cc8376339af81c05dbb119ad061ff96cfb0b57778c12144117e31c29976283d5` |
| `mesi_snoop_parallel.sv` | `0120f78121840e641141ff4ee22217061e10ce8e169ab5937c23e617e25df7e8` |
| `../rtl/mesi_scalable.sv` | `60e1c1ec426fbdf6865d04819c80f64431d2a56effa7ec91b781a2102ddd939c` |
| `tb_arch.sv` | `ff65eb48b588d944555499d0a97c0d061abf3d515f0800fd3c91852ae8fdfde5` |

## Analysis scope

`sweep-v1-extended-analysis.md` reports paired five-seed cycle and latency
ratios, geometrically averaged over 14 synthetic workloads. It compares
`ORDERED=1,RIDE=3` with `ORDERED=1,RIDE=0`, and separately compares
`HOLD=32,GAP=2,RIDE=3` with `HOLD=0,GAP=0,RIDE=3`. The latter changes a
combined hold policy and is not an isolated causal estimate of holding.
These results are simulation evidence only; they do not establish application
performance.
