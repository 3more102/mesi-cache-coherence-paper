# Locality-Aware baseline analysis

The archived matrix contains 1580 rows and exactly covers
the planned 1580 configuration/seed/think keys. The checker
validated the full row matrix and 490 matched RIDE rows
for the think-4 comparisons. Ratios are cycle speedups for RIDE over
the Locality-Aware reimplementation; values above 1 favor RIDE.

For each seed, the ratio is the geometric mean across 14 synthetic
workloads. The table reports the mean and two-sided 95% Student-t
interval across the five paired seed-level geometric means (df=4).

| Cores | PCT | RIDE / Locality cycle ratio (95% CI) |
|---:|---:|---:|
| 2 | 4 | 1.265 (1.258–1.272) |
| 4 | 4 | 1.398 (1.395–1.402) |
| 8 | 4 | 1.549 (1.541–1.558) |
| 16 | 2 | 1.643 (1.632–1.653) |
| 16 | 4 | 1.704 (1.694–1.715) |
| 16 | 8 | 1.910 (1.900–1.921) |
| 32 | 4 | 1.874 (1.858–1.889) |

## Scope

This Locality-Aware design is a simplified reimplementation, not the
authors' code. It is a simulation comparison only; it is not formally
proven and does not model a network. The PCT variants are reported
separately at P16 because the measured result depends on that threshold.
The workload set is synthetic, so these ratios are not application
performance claims.

Source: `platform/directory/results/locality.csv`; V1 RIDE comparator: `platform/directory/results/sweep.csv`.
