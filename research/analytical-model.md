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

Let `T0` be the service time of one no-rider transaction from bank acceptance
through completion of its requester. Suppose `n` requests to one line are
already queued before the first grant cycle, all are eligible, and no other
line competes for that bank. A conventional directory serves one request per
transaction, giving the idealized work

`C_dir(n) = n T0`.

With RIDE, the first transaction serves the `n - 1` queued riders at one
request per cycle and then grants the line to its original requester:

`C_ride(n) = T0 + (n - 1)`.

The corresponding idealized throughput ratio is

`S(n) = C_dir(n) / C_ride(n) = n T0 / (T0 + n - 1)`.

This expression is conditional, not a general performance guarantee. It
assumes the whole group is present at the first grant cycle. Requests arriving
after the rider set closes, bank conflicts, probe timing, core think time,
line sharing, and multi-round sessions all change the realized result. A
rider gets no private copy, so a later access by that core can still miss.
The formula is useful for identifying the main trade-off: RIDE exchanges
repeated network and coherence transactions for one-cycle home-side service
steps.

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
response bound passes at two cores for `SESSION=128`, `LINGER=24`, `RAM=0`.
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

## Scope of a next model

A useful extension would model the probability that `k` same-line requests
are resident at the bank by the grant cycle, the per-bank arrival rate, and
the share of requests to other lines. The expected transaction time would
then mix the `k`-rider cases with the no-rider case, while a queueing term
would represent bank conflicts. Calibration requires the completed V2
session matrix. No closed-form throughput prediction is claimed yet.
