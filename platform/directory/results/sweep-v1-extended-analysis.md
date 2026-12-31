# Extended V1 riding analysis

This report uses the validated 9,110-row extended sweep. Each ratio is
computed per seed as the geometric mean across 14 synthetic workloads;
the table reports the mean and two-sided 95% Student-t interval across
five paired seed-level geometric means (df=4). Values above 1 favor the
candidate. These are synthetic throughput/cycle comparisons.

| Cores | Think | Ordered+RIDE cycles (95% CI) | Ordered+RIDE latency (95% CI) | Hold+RIDE vs RIDE cycles (95% CI) | Hold+RIDE vs RIDE latency (95% CI) |
|---:|---:|---:|---:|---:|---:|
| 2 | 0 | 1.091 (1.078–1.103) | 1.094 (1.083–1.106) | 1.060 (1.054–1.066) | 1.061 (1.055–1.068) |
| 2 | 4 | 1.046 (1.039–1.053) | 1.077 (1.066–1.088) | 0.999 (0.996–1.002) | 1.000 (0.994–1.005) |
| 4 | 0 | 1.108 (1.102–1.115) | 1.120 (1.113–1.127) | 1.041 (1.040–1.042) | 1.044 (1.042–1.045) |
| 4 | 4 | 1.135 (1.126–1.144) | 1.189 (1.176–1.201) | 0.997 (0.994–0.999) | 0.996 (0.991–1.001) |
| 8 | 0 | 1.184 (1.181–1.187) | 1.194 (1.191–1.198) | 1.041 (1.040–1.043) | 1.042 (1.040–1.044) |
| 8 | 4 | 1.252 (1.244–1.261) | 1.339 (1.324–1.355) | 0.997 (0.992–1.001) | 0.996 (0.989–1.003) |
| 16 | 0 | 1.308 (1.305–1.312) | 1.318 (1.315–1.321) | 1.035 (1.033–1.036) | 1.038 (1.036–1.039) |
| 16 | 4 | 1.393 (1.384–1.402) | 1.508 (1.495–1.520) | 0.997 (0.994–1.000) | 0.995 (0.992–0.997) |
| 32 | 0 | 1.440 (1.436–1.444) | 1.449 (1.447–1.451) | 1.031 (1.030–1.032) | 1.031 (1.030–1.032) |
| 32 | 4 | 1.549 (1.535–1.563) | 1.665 (1.658–1.671) | 0.998 (0.995–1.000) | 0.997 (0.992–1.002) |

The paired tables cover 1400 configuration/workload/seed/think
comparisons across ordered and held variants. `Ordered+RIDE` compares
`ORDERED=1,RIDE=3` against `ORDERED=1,RIDE=0`. `Hold+RIDE` compares
`HOLD=32,GAP=2,RIDE=3` against `HOLD=0,GAP=0,RIDE=3`; this is a combined
hold-policy comparison, not an isolated estimate of hold's causal effect.

All workloads are synthetic. The Locality-Aware implementation is
analyzed separately because it is a simplified reimplementation.
