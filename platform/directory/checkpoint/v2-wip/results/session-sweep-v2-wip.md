# V2 session matrix (WIP)

This report is generated from the 300-row, five-seed matrix. The
validator checks exact matrix coverage, 150 register/RAM pairs, and
50 session-off rows matching all 14 V1 integer metrics. Workload 3 is
false sharing; workload 13 is its padded control. The control is
identical across all session settings for every reported metric.

Each row below uses `RAM=0`; exact `RAM=0`/`RAM=1` parity is checked
for all output fields. Intervals are two-sided 95% Student-t intervals
over five seeds (df=4). Speedup ratios pair by seed and favor the
session setting when greater than 1. Jain fairness is a mean with the
observed seed range, not a confidence interval.

| Cores | SESSION/LINGER | Mean cycles (95% CI) | Cycle ratio (95% CI) | Mean latency (95% CI) | Latency ratio (95% CI) | Rider share | Jain mean (observed range) |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 2 | 0/0 | 9415.0 (9216.0–9614.0) | 1.000 (1.000–1.000) | 5.376 (5.244–5.507) | 1.000 (1.000–1.000) | 20.59% | 0.999994 (0.999980–1.000000) |
| 2 | 32/4 | 14179.4 (13641.2–14717.6) | 0.664 (0.652–0.676) | 10.129 (9.690–10.568) | 0.531 (0.518–0.544) | 98.76% | 0.999998 (0.999990–1.000000) |
| 2 | 128/24 | 8034.2 (7923.8–8144.6) | 1.172 (1.160–1.184) | 3.945 (3.930–3.960) | 1.363 (1.333–1.392) | 98.62% | 0.999848 (0.999790–0.999890) |
| 4 | 0/0 | 12048.6 (11927.9–12169.3) | 1.000 (1.000–1.000) | 7.886 (7.782–7.990) | 1.000 (1.000–1.000) | 58.82% | 0.999650 (0.999320–0.999900) |
| 4 | 32/4 | 11495.0 (11327.8–11662.2) | 1.048 (1.033–1.063) | 7.126 (7.021–7.230) | 1.107 (1.084–1.130) | 99.11% | 0.997768 (0.996400–0.998830) |
| 4 | 128/24 | 8445.0 (8414.4–8475.6) | 1.427 (1.415–1.438) | 4.223 (4.202–4.245) | 1.867 (1.842–1.893) | 99.77% | 0.998188 (0.997870–0.998380) |
| 8 | 0/0 | 12088.8 (11959.6–12218.0) | 1.000 (1.000–1.000) | 7.885 (7.833–7.936) | 1.000 (1.000–1.000) | 58.83% | 0.999688 (0.999450–0.999830) |
| 8 | 32/4 | 11534.2 (11388.9–11679.5) | 1.048 (1.032–1.064) | 7.125 (7.060–7.190) | 1.107 (1.090–1.123) | 99.26% | 0.997858 (0.997030–0.998640) |
| 8 | 128/24 | 8473.6 (8432.8–8514.4) | 1.427 (1.406–1.448) | 4.233 (4.220–4.247) | 1.863 (1.852–1.873) | 99.80% | 0.998088 (0.997840–0.998320) |
| 16 | 0/0 | 12146.2 (12005.9–12286.5) | 1.000 (1.000–1.000) | 7.883 (7.835–7.930) | 1.000 (1.000–1.000) | 58.76% | 0.999690 (0.999610–0.999720) |
| 16 | 32/4 | 11714.6 (11570.1–11859.1) | 1.037 (1.015–1.059) | 7.150 (7.077–7.223) | 1.102 (1.085–1.120) | 99.30% | 0.997738 (0.997400–0.998350) |
| 16 | 128/24 | 8531.8 (8470.5–8593.1) | 1.424 (1.408–1.439) | 4.234 (4.228–4.240) | 1.862 (1.851–1.872) | 99.72% | 0.998084 (0.997810–0.998350) |
| 32 | 0/0 | 12160.4 (12040.7–12280.1) | 1.000 (1.000–1.000) | 7.876 (7.842–7.909) | 1.000 (1.000–1.000) | 58.67% | 0.999672 (0.999640–0.999710) |
| 32 | 32/4 | 11725.8 (11593.7–11857.9) | 1.037 (1.018–1.056) | 7.162 (7.108–7.217) | 1.100 (1.089–1.110) | 99.37% | 0.997704 (0.996890–0.998040) |
| 32 | 128/24 | 8533.8 (8474.3–8593.3) | 1.425 (1.410–1.440) | 4.232 (4.227–4.238) | 1.861 (1.854–1.868) | 99.71% | 0.998102 (0.997850–0.998260) |

## Interpretation and limits

`SESSION=32/LINGER=4` regresses at P2 but gives a modest cycle gain
from P4 onward. `SESSION=128/LINGER=24` improves this false-sharing
case at every tested core count: 1.172× at P2 and 1.424×–1.427× at
P4–P32. Mean issue-to-response latency improves by 1.363× at P2 and
1.861×–1.867× at P4–P32. Observed rider share is about 99% for both
session settings; observed Jain fairness remains at least 0.9964.

These are synthetic targeted workloads, not application results. Only
one line-session parameterization per session length is tested, so the
matrix does not isolate `SESSION` from `LINGER`. The session-enabled
progress proof currently passes only at P2; the P4 attempts time out.
Do not treat this WIP result as a broad V2 performance claim.
