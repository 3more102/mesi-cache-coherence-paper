# Two-interface MESI RTL reference implementation

Two blocking testbench interfaces, each with a private four-set direct-mapped
write-back cache (two 32-bit words per line), arbitrate against 64 words of
shared memory. The model serializes all accepted requests centrally, including
local completions. The multi-cycle bus handles snoops, upgrades and dirty
victims. This is a new, deliberately small model for the paper, not Coherex,
a processor core, or a hardware-performance prediction.

## Reproduce

From Bash (or WSL on Windows), with Icarus Verilog 12.0 and vvp installed:

    ./run.sh | tee actual.csv
    diff -u results/measurements.csv actual.csv

The testbench uses fixed seeds and checks 960 responses/retirements per bus
latency (958 data comparisons plus two responses checked for arbitration order).
It checks single-writer/exclusive ownership and equal shared data after clock
edges, with directed transitions, a dirty conflict eviction, a two-port
simultaneous request, a seeded 640-operation scoreboard and final full-address
readback. The independent expected values are updated only for retired writes.
A temporary negative-control build that used memory instead of forwarded cache
data failed the directed dirty-owner read. The passing source is unchanged.

## Workloads and counters

Each case runs 32 measured operations; warm-up and readback are excluded.
Mode 0: alternating stores to different words on one line (x=0, y=1).
Mode 1: matched separate-line control and private stores (x=0, y=2).
Mode 2: alternating stores to the same word (true sharing; x=y=0).
Mode 3: alternating shared reads of the same word after warm-up (x=y=0).
Mode 4: C0 writes and C1 reads after each preceding request retires (x=y=0).
The two locations in the false-sharing pair are verified by DUT loads from
the opposite interfaces after the measured window.

The window counts cycles from first accepted request through final response,
inclusive. Request latency instead counts edges between acceptance and response,
so a same-edge local completion has latency zero. Occupancy counts clock edges
with the bus busy; ownership counts completed bus acquisitions by writers,
not silent E-to-M changes. Invalidations and write-backs count committed
events; dirty ownership transferred directly to another writer is not a
memory write-back. There is no tag-hit metric in this build: local completion
is explicitly the share requiring no bus transaction.

The test uses forced alternating issue, fixed bus service time, no injected
contention during measured traces, and a single simulator. Four cores,
CPU execution, FPGA synthesis/timing and full memory consistency are out of
scope. The three bus latencies are a model sensitivity sweep, not distinct
hardware measurements.

## Additional experiment: writer burst length

Run `bash run_bursts.sh | tee bursts.csv` and compare it with
`diff -u results/burst_sweep.csv bursts.csv`. The sweep uses the same RTL
as the baseline. Each writer makes 16 stores, using a fixed sequence of
values, with turns of 1, 2, 4, 8, or 16 stores. Warm-up ends with interface
0 owning the first word's line. The two word layouts and three bus service
times yield 30 configurations. Each latency setting checks 360 responses
including warm-up and readback; counters exclude both. For each setting,
opposite-interface reads must return 115 and 147 after the timed trace.

At three-cycle service, the same-line window is 125, 77, 53, 41, or 35
cycles across increasing burst lengths; the separate-line control is always
32 cycles. The experiment models serialized, fully specified traces, not
external batching delay or concurrent queueing.

## Additional experiment: simultaneous writer arrivals

Run `bash run_contention.sh | tee contention.csv` and compare it with
`diff -u results/contention.csv contention.csv`. The test offers both initial
stores together and each writer holds its request until acceptance. Offer
wait and accepted service time are measured independently. All six layout
and service-time combinations check returned values, accepted/retired
ordering and the final words. Per latency there are 72 checked responses,
including warm-up and readback. The fixed-priority negative control
temporarily replaces the arbiter's round-robin choice with port 0 when both
requesters are valid; the test rejects the first unexpected grant order.
This is a focused check, not a general fairness proof.

## Additional experiment: tag hit versus local completion

Run `bash run_tag_trace.sh | diff -u results/tag_trace.csv -`.
The trial checks 110 responses per latency, including warm-up and final
readback, across three 32-store modes. Mode 0 writes separate lines from
Exclusive; mode 1 writes the same separate lines with a preloaded Shared
peer copy of each; mode 2 writes different words on one line, initially
Shared. Before each serialized measured request, its matching valid tag,
state, and eventual local completion are classified independently. A
simulated mutation that permits a Shared store to complete without an
upgrade is rejected by the exclusive-ownership invariant. At 3-cycle
service, modes 0 and 1 both hit 32/32 tags but finish in 32 and 38 cycles;
mode 2 hits 1/32 tags and completes none locally.
