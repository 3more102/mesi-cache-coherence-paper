# V2 P2 session sensitivity subset (WIP)

This is a five-seed, two-core subset, not the full V2 performance matrix.
It measures the false-sharing workload (3) and padded false-sharing control
(13), with think time 4 and 1,000 operations/core. The design uses one bank,
16 sets, four words/line, 2-cycle hops, 8-cycle memory, `RIDE=3`, and
`ORDERED=0`. Each session configuration was simulated with both `RAM=0` and
`RAM=1`.

| SESSION / LINGER | RAM | Workload | Mean cycles (95% CI) | Mean issue-to-response latency (95% CI) | Rider share | Jain mean (observed range) |
|---|---:|---|---:|---:|---:|---:|
| 0 / 0 | 0 or 1 | false sharing | 9,415 (9,216–9,614) | 5.376 (5.244–5.507) | 20.59% | 0.999994 (0.999980–1.000000) |
| 32 / 4 | 0 or 1 | false sharing | 14,179 (13,641–14,717) | 10.129 (9.690–10.568) | 98.76% | 0.999998 (0.999990–1.000000) |
| 128 / 24 | 0 or 1 | false sharing | 8,034 (7,924–8,145) | 3.945 (3.930–3.960) | 98.62% | 0.999848 (0.999790–0.999890) |

The `SESSION=32`, `LINGER=4` setting regresses against the baseline: the
paired baseline/session cycle ratio is 0.664 (95% CI 0.652–0.676), and the
mean-latency ratio is 0.531 (0.518–0.544). `SESSION=128`, `LINGER=24`
improves this two-core workload: the paired cycle ratio is 1.172
(1.160–1.184), and the mean-latency ratio is 1.363 (1.333–1.392). Ratios
above one favor the session setting.

The padded control remained unchanged at a mean 5,068 cycles and 1.020
cycles/request, with zero riders, for all session settings and both storage
modes. Across all 30 matched configuration/seed pairs, every output field was
identical between `RAM=0` and `RAM=1`. The ten `SESSION=0`, `RAM=0` rows also
matched all V1 integer measurements exactly.

The results show strong parameter sensitivity, not a general V2 win. Only P2,
two synthetic workloads, and five seeds are covered. No session-enabled
formal result follows from these measurements. The full 2–32-core matrix and
multi-parameter sensitivity study remain open.
