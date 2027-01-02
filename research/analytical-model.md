# Analytical model for ride-along service

This is a first-order model for reasoning about the mechanism, not a fitted
prediction of the simulator. It assumes a blocking L1, one service transaction
per home bank, and no speculative requests or store buffer.

## Cold miss

Let `H` be one network traversal in cycles and `M` the home-array delay. The
directory harness's unloaded clean miss takes

`L_cold = 2H + M + 1`

cycles from issue to fill. RIDE does not change this uncontended path: with no
eligible request waiting for the same line, its rider set is empty.

## A queued same-line burst

Let `T0` be the effective interval from starting a no-rider bank service until
its requester completes and the bank can begin the next service. Suppose `n`
requests to one line are present at that bank before the first grant cycle, all
are eligible, and no other line competes for the bank. A conventional directory
serves one request per transaction, giving the idealized work

`C_dir(n) = n T0`.

With RIDE, the first transaction serves the `n - 1` queued riders at one
request per cycle and then grants the line to its original requester:

`C_ride(n) = T0 + (n - 1)`.

The idealized throughput ratio is

`S(n) = C_dir(n) / C_ride(n) = n T0 / (T0 + n - 1)`.

For the same synchronized batch, the directory's response times are
`T0, 2T0, ..., nT0`, so its mean post-admission latency is
`L_dir(n) = T0 (n + 1) / 2`. RIDE completes the riders at
`T0, T0 + 1, ..., T0 + n - 2` and the original requester at `T0 + n - 1`.
The mean is therefore

`L_ride(n) = T0 + (n - 1) / 2`.

The corresponding latency ratio is

`L_dir(n) / L_ride(n) = T0 (n + 1) / (2 T0 + n - 1)`.

These expressions are conditional, not general performance guarantees. They
assume a synchronized batch is already present at service start, a fixed `T0`,
an immediately reusable bank, and no competing line. Requests arriving after
the rider set closes, bank conflicts, probes, core think time, line sharing,
and multi-round sessions change the result. Riders receive no private copy, so
a later access by that core can still miss.

For batches of size `N >= 1` with probabilities `p_n`, a service-conditioned
steady-state extension is:

```
throughput_dir  = 1 / T0
throughput_ride = E[N] / (T0 + E[N] - 1)
speedup         = T0 E[N] / (T0 + E[N] - 1)

mean_latency_dir  = T0 (E[N²] + E[N]) / (2 E[N])
mean_latency_ride = T0 + (E[N²] - E[N]) / (2 E[N])
```

The latency expressions weight each batch by its number of requests. This
extension still assumes fixed service time, synchronized batches, and no
inter-batch queueing. The current sweep records aggregate `rides` and
`transactions`, not the grant-time batch-size histogram, so it cannot identify
`E[N²]` or calibrate this model. These formulas describe idealized service
behavior; they are not fitted to the V1 or V2 measurements.

## Formal worst-case bound

The RTL carries a separate conservative response bound. For the parameters
and definitions in `platform/directory/checkpoint/v2-wip/formal/progress.svh`,
let `P` be ports, `B` banks, `H` hop cycles, `M` memory cycles, and `R` the
ride term (`P - 1` when riding is enabled, otherwise zero). Let `X` be the
ownership-hold term (`HOLD + 2` when enabled, otherwise zero), and `S` the
session term (`SESSION + P + M` when sessions are enabled, otherwise zero).
Then:

```
T = 4H + (5 + X)B + M + R + S
Q = T + P(T + 1)
A = H - 1 + Q
K = 2A + 1
```

`T` bounds a bank transaction after lookup begins; `Q` bounds a request from
arrival at its home; `A` adds request traversal from issue; and `K` covers a
dirty eviction followed by the miss. The proof checks that each waiting
request's rank decreases and that `age + rank <= K`. This is a safe upper
bound, not a latency estimate. V1's end-to-end response-bound proof is
inductive through 16 cores. At 32 cores, the long Yices induction timed out
after 56:41 and a minimal-geometry ABC-PDR attempt timed out at 300 seconds
after frame 9; neither produced a counterexample. V2's session-enabled
response bound passes at two cores for `SESSION=128`, `LINGER=24` in both RAM
modes: `RAM=0` at minimal geometry and `RAM=1` at default two-word geometry.
The default-geometry
four-core, two-bank Yices proof and the minimal one-word four-core Z3 and
ABC-PDR proofs each timed out without a counterexample.

## Measurement cross-check

The exact integer cycle counts in the archived V1 sweep show a 1.955× to
1.959× cycle ratio for false sharing from 4 to 32 cores at think time 4,
with five paired seeds. About 58.7%–58.8% of operations complete as riders in
those configurations; the padded control has zero riders. These values
support the proposed mechanism in this synthetic case, but the idealized
formula above is not fitted to them. The recovered V1 mean-latency and
fairness fields are validated and available.

The complete V2 session matrix contains 300 five-seed rows over 2–32 cores,
two synthetic workloads, three session settings, and both RAM modes. The
validator checked all 150 register/RAM pairs, all 50 session-off integer
comparisons against V1, and exact result invariance on the padded control.
For false sharing, `SESSION=32/LINGER=4` regresses at P2 (cycle ratio 0.664)
but gives 1.037×–1.048× cycle gains at P4–P32. `SESSION=128/LINGER=24`
gives 1.172× at P2 and 1.424×–1.427× at P4–P32; mean-latency ratios are
1.363× and 1.861×–1.867×. This confirms substantial parameter sensitivity,
not a workload-general prediction. The model remains unfit and the results
remain WIP because only two synthetic workloads and one `SESSION`/`LINGER`
pair per session length are covered.

## What the model still needs

The batch-size distribution at grant time, per-bank arrival process, and
fraction of requests to other lines are not recorded by the current aggregate
sweep. Those measurements are needed to estimate `p_n`, add bank queueing, and
test the model against cycle and latency results. Until then, the equations
above are sensitivity relations for an idealized batch, not a general
prediction. The completed V2 session matrix is useful for comparison but does
not supply the missing batch histogram.
