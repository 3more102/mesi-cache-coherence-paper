# External cycle ledger and sustained-traffic fairness

An additive verification/performance-accounting lane for the existing
blocking two-/four-port MESI test model. It is separate from original paper
measurements, the cycle scoreboard, and the finite-state trace replay.
The RTL and those earlier artifacts remain untouched.

## Reproduce

```sh
bash reproduce_cycle_ledger.sh
(cd reproduction && sha256sum -c CYCLE_LEDGER_SHA256SUMS)
```

Python 3 and Icarus Verilog 12.0 are required. The runner captures a raw
pre-/post-edge CSV for each of 24 configurations/seeds, then independently
analyzes it with Python. Raw CSV and detailed JSON diagnostics can be retained
in a new directory:

```sh
cd reproduction
bash run_cycle_ledger.sh /path/to/new/evidence-directory
```

The output directory must not exist. Default temporary captures are removed.
The branch stores canonical results and hashes rather than large raw traces.
`IVERILOG` and `VVP` override executable paths.

## Analytic saturation control

After warming a dirty private line in each port's distinct set, every port
alternates stores between two tags of that same set. There is no inter-port
address sharing. Each offer remains stable until accepted. Since every
saturated store conflicts with the previous dirty resident, the declared
blocking model must perform exactly one dirty victim writeback then one
refill/ownership operation. With configured bus service latency L this requires
2L cycles from acceptance to response. The next grant can occur one cycle
after completion, so the exact saturated interval is 2L+1 cycles for one
accepted transaction.

For P ports and B stores per port, acceptance order is round robin.
Starting when all offers are issued, first-round waiting times are
p(2L+1) for port index p. Afterward each port offers its next request as
soon as its prior response completes and waits (P−1)(2L+1) cycles.
The model must complete PB transactions in PB(2L+1) captured saturation
cycles, with no invalidations/local hits and exactly one eviction per store.
These predictions are arithmetic consequences of this declared blocking
model, not measured processor/hardware throughput. The workload is a new
synthetic stress control, not a revision of paper results.

## Independent ledger checks

An Icarus testbench logs actual pre-edge offer payloads, ready, and busy;
post-edge valid/data, busy and all event pulses. The external Python
analyzer reconstructs one global accepted transaction, from stable waiting
offers through grant, service and completion/cancellation. It checks:

* contiguous cycles, strict field ranges, exact round-robin grant/response
  order and matching busy transitions;
* waiting offer stability, per-port wait histograms, service histograms,
  and no more than P−1 intervening grants for an uncanceled stable offer;
* conservative wait watchdog P(2L+1)−1 cycles: an already in-flight maximum
  2L-cycle service plus at most P−1 additional maximum transaction intervals;
* local versus bus service timing, ownership/invalidation/copy accounting,
  and intermediate writeback versus final dirty-read writeback conservation;
* independent architectural memory and exact returned data, reset
  cancellations of accepted and waiting requests, and full final readback;
* global and per-port offer/accept/complete/cancel conservation and disjoint
  phase-cycle accounting (reset, grant, pending, idle).

After the analytic saturation section, 5,000 asymmetric traffic cycles
exercise port 0 frequent offers and reduced probabilities for later ports,
hot/shared and arbitrary word addresses, and periodic reset with accepted
and waiting requests in flight. Synchronous reset clears memory in this
experimental model. A zero-length drain phase is permitted if no work is
outstanding. A full readback of 64 words through each port follows.

The external analyzer deliberately does not reconstruct every internal
MESI cache state or infer bus ownership based on physical signals; the
earlier independent scoreboard and state replay provide complementary
state-transition evidence. This checks observed traces against declared
protocol/latency accounting; it is not a formal fairness guarantee for
all possible histories, physical timing, RTL synthesis, or a processor.

## Negative controls

Seven temporary trace corruptions must be rejected with targeted errors:
missing cycle, duplicate grant, modified waiting data, wrong post-busy,
missing eviction pulse, corrupted response and unknown value.
Three actual compiled temporary RTL mutants (fixed priority, extra service
cycle, suppressed ownership event) must finish native capture and then
fail the intended independent ledger assertion. Neither the canonical
RTL nor the source capture data are modified by these controls.

The compact verified `results/cycle_ledger_summary.csv` is regenerated from
the per-configuration JSON ledgers. Its SHA-256 is included in the canonical
log alongside each raw trace/JSON digest. Observed wait maxima and analytic
upper bounds are reported separately.
