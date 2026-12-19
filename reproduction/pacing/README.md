# Paced-request Crossover Experiment

The paper's saturated false-sharing result measures a useful stress case, but
does not show how the result changes when requests arrive farther apart. This
supplement varies the scheduled arrival rate without modifying the MESI RTL.

## Method

Each run schedules 64 stores, alternating through 2 or 4 blocking interfaces
in round-robin order. The same-line layout writes disjoint words of a
four-word line; the separate-line control writes one word per interface on
different lines. Within a matched pair, store order, values, release times,
port counts, and bus settings are identical. Each run starts from warmed
read states. We sweep modeled bus service (1, 3, 6 cycles) and global release
gap (0, 1, 2, 4, 8 cycles). Gap 0 releases all requests at once to the source
queues; each interface can offer only one outstanding request.

The bench records scheduled release, actual first offer, acceptance, and
response, separating delays due to a blocked source from arbiter delay and
in-model service. Percentiles use the nearest rank (the 61st of 64 sorted
release-to-response delays). Completion window counts from first release
through last response, inclusive; it includes idle cycles imposed by pacing.
Same-edge completion is reported as zero elapsed cycles, not as zero work.
After measurement, every interface reads every written word.

## Four interfaces, three-cycle bus service

| Release gap | Completion window, same/separate | P95 delay, same/separate |
|---:|---:|---:|
| 0 (burst) | 256 / 64 | 243 / 60 |
| 1 | 256 / 64 | 183 / 0 |
| 2 | 256 / 127 | 123 / 0 |
| 4 | 256 / 253 | 3 / 0 |
| 8 | 508 / 505 | 3 / 0 |

All values are modeled cycles. At gap 4, queueing disappears in both layouts,
but the same-line trace still executes 64 ownership operations (192 busy
cycles) versus none for separate lines. The window difference narrows from
192 cycles in the burst to 3 because the externally chosen release schedule
dominates elapsed time, not because coherence traffic disappeared. A
three-cycle bus transaction reserves an acceptance slot for four clock
edges in this model. This crossover is specific to the tested shared bus,
cache geometry, warmed write trace, and deterministic arrival process.
It does not estimate speedups on a real processor, FPGA, mixed workload,
or a fabric with overlapping transactions.

![Completion time and p95 request delay versus pacing](figure.svg)

## Reproduce

From the repository root, run `python3 reproduction/pacing/run.py` using
Icarus Verilog 12.0. The script checks every timestamp against an independent
constant-service queue recurrence, 600 cross-port reads, all 60 summary
rows against [the frozen CSV](paced_writes.csv), and the 12 saturated rows
against the original dataset. To regenerate the figure from the CSV:
`python3 reproduction/pacing/plot.py figure.svg` (Matplotlib required).
