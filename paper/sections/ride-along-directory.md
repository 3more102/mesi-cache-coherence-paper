# Ride-Along Service: Completing Contended Accesses at Home in a Verified Directory Protocol

Working manuscript draft. RTL, proofs, measurements and figures are versioned
with this paper so the claims can be reproduced from the repository.

## Abstract

Directory coherence serializes ownership transfers even when a home bank can
see other requests for the same line already waiting. Ride-along service
(RIDE) uses that queue at grant time: the bank applies waiting stores or
returns waiting reads before it grants the line to the original requester.
Riders receive no private copy, so the mechanism adds no directory state and
needs no predictor. We evaluate a synthesizable MESI implementation against
matched directory and snooping controls in a cycle-accurate simulator. The V1
five-seed sweep spans 14 synthetic workloads and 2–32 cores. In the
false-sharing workload with four cycles of think time, RIDE reduces simulated
cycles by about 49% relative to a conventional directory from 4 through 32
cores and improves mean request latency by about 2.46×; its padded control
has no riders. Across those five core counts, observed Jain fairness for RIDE
is 0.99965–0.99969. The result is workload-specific:
private and low-contention cases offer little opportunity to batch. Coherence
is inductively proven for the listed fixed parameter sets through 32 cores;
the end-to-end response bound is proven through 16 cores. The 32-core
response-bound induction timed out without a counterexample. A corrected
7,870-row replay restored the fractional latency and fairness columns, and
every retained integer metric matches the archived dataset. A later
line-session extension is under
formal and performance evaluation and is not included in these V1 results.

**Keywords:** directory coherence, false sharing, MESI, formal verification,
request coalescing

## Motivation

When several cores write one line, an invalidation protocol moves the whole
line once per store. Each trip pays for a request, a probe, a reply and a
grant, and serves one core. The other cores wait at the home node, and home
can see them. Yet a conventional blocking directory ignores that queue until
the transaction ends, then repeats the full trip for the next core.

Earlier work avoids these trips in several ways. It performs selected
operations at memory [Laudon 1997, Fang 2007], combines requests in the
network [Gottlieb 1983, Pfister 1985], keeps lines with low locality in the
shared cache [Kurian 2013], buffers commutative updates [Zhang 2015], or gives
cores private copies of falsely shared lines [Patel 2024]. These approaches
rely on new instructions, a learned mode, or extra metadata. VAMOs [Ferrer
2026] does inspect the home's request queue, but uses it to train a predictor
for later atomic operations and leaves the current request's service unchanged.

We ask what a directory gains from acting on that queue at once, for ordinary
loads and stores, with no predictor.

## Design

**Baseline.** Each core has a direct-mapped L1 with one outstanding miss and a
victim buffer. Lines interleave across home banks. Each bank holds a slice of
memory and a full-map directory, and serves one transaction at a time.
Different banks work in parallel. Clean evictions are silent.

![RIDE architecture and grant-time service](../figures/ride-architecture.svg)

**Figure 1.** Private L1s send misses through the message network to a banked
directory. RIDE serves eligible same-line requests already waiting at the
home on the first grant cycle, before the original requester receives the
line. The drawing is schematic; it does not show physical network topology.

**Ride-along service.** Store requests carry their word to home. Consider the
moment a bank is ready to grant line *x* to core *w*. Every other copy that
conflicts has been invalidated or downgraded, and the bank holds the newest
data. Any request for *x* that is already waiting at the bank can then finish:

- If *w* is storing, each waiting load or store is applied to the outgoing
  data and answered, one per cycle. These cores receive no copy. Core *w* then
  receives the line in M.
- If *w* is loading, each waiting load receives an S copy. An exclusive grant
  becomes shared.

The set of riders closes on the first grant cycle, so later arrivals cannot
delay *w*. With *P* cores, *w* waits at most *P* − 1 extra cycles.

**Why it is coherent.** A rider's access takes effect in its service cycle.
At that point no other core holds a conflicting copy, so riders are ordered by
service and all precede *w*. A core performing an upgrade must give up its
shared copy when it issues the request, because a rider may write the line
first. Our first version kept that copy. The self-checking harness rejected it.

**What it does not do.** It does not remove later misses, so it does not
eliminate false sharing. It has no effect when nobody waits. It serves loads
and stores only. Atomic read-modify-write operations are not implemented.

## Related work and novelty boundary

Combining requests is established. The NYU Ultracomputer and later
multistage-network work combine same-address operations in the network
[Gottlieb et al., 1983; Pfister and Norton, 1985]. Active Memory Operations
and the SGI Origin place selected operations at memory [Fang et al., 2007;
Laudon and Lenoski, 1997]. These designs establish both request combining
and home-side execution, but focus on uncached shared memory or operations
selected by software rather than ordinary accesses already queued for a
cached MESI line.

Miss coalescing is also established. Intra-Cluster Coalescing uses a cluster
merge table to combine GPU L1 misses from different SMs before NoC injection,
then fans the response out to waiting SMs
([Wang et al., IPDPS 2018](https://doi.org/10.1109/IPDPS.2018.00108)).
The closest reviewed analogue is the Cluster Request Buffer in the
Cluster Cache Monitor journal article: it records same-address hits-on-miss
within a cluster before NoC injection and forwards the returning data to the
waiting network interfaces
([Li et al., 2015](https://doi.org/10.1007/s10766-014-0339-0)). Dynamically
Linked MSHRs instead changes how GPU miss-tracking slots are allocated between
primary and secondary misses
([Gu and Chen, ICS 2019](https://doi.org/10.1145/3330345.3330390)). These works
mean that same-address request merging and response fan-out are not RIDE's
novelty claim. RIDE lets requests reach the home bank, then serves eligible
reads and stores inside the active MESI grant transaction before the original
requester receives the line. The difference is the service point and
transaction behavior, not coalescing by itself.

Home-side access to ordinary data is closer. GLOW and Locality-Aware
coherence let selected reads or writes use shared data without first moving a
private line [Kaxiras and Goodman, 1996; Kurian et al., 2013]. Their mode or
per-core history determines which accesses remain remote. RIDE instead uses
the current request queue: only same-line accesses already waiting when the
grant becomes due can ride, and the original requester still receives the
ownership grant. False-sharing repair such as Patel et al. [2024] addresses
the later-miss problem more directly by preserving private copies with
finer-grained access metadata; RIDE does not remove those later misses.

The queue itself is not a novelty claim. VAMOs [Ferrer et al., MICRO 2026]
searches the home queue to train a predictor for future atomic operations;
RIDE changes service of eligible requests in the current MESI transaction.
Ownership-delay designs such as Mirage and Lease/Release hold a page or line
for a time window, which is a different policy from completing waiting
requests at home. The repository's [related-work matrix](../../research/RELATED_WORK.md)
records these differences and source-audit status. Full texts were consulted
for the Cluster Cache Monitor journal article, Intra-Cluster Coalescing, and
DL-MSHR. This remains a targeted review; several other entries rely on
abstracts or public summaries, so a broader full-text citation search remains
necessary before submission. We make no absolute “first” claim.

## Verification

We separate what is proven from what is tested.

**Coherence.** One symbolic word stands for every word. Assertions relate it
to every cache, victim buffer, message and directory entry, and close under
induction in Yosys and SymbiYosys. The proof therefore holds for unlimited
time and any traffic, at each fixed parameter set. It covers 2 to 32 cores.
The 32-core instances use two one-bit lines that share a set, the smallest
memory with an eviction conflict.

**Service bound.** An access waiting for a line when a store transaction for
that line starts completes within that transaction. This is proven with the
invariants above.

**Progress.** Each waiting core has a countdown that bounds the cycles to its
answer, and we prove that it falls every cycle. This excludes deadlock,
livelock and starvation in one property. `platform/directory/README.md` gives
the bound and `formal/outcomes.txt` lists the proven sizes.

**Do the checks work?** We inject single faults. Simulation must reject all 22
data faults, and the formal checks must reject those and four progress faults.
Coverage goals confirm that the races of interest are reachable.

**Limits.** Parameters are fixed in each proof. The parallel snooper is tested
in simulation, not proven. Selected routed netlists are compared with the RTL
in simulation, which is not an equivalence proof.

## Method

All designs run in one harness with identical per-core request streams, five
seeds and 1,000 operations per core. The network takes 2 cycles per traversal,
the home array 8 cycles and a snooping bus transfer 4 cycles, unless stated.
Cores block on a miss. *Think* is the mean idle time between a response and
the next request.

We compare against four designs:

1. a serialized snooper that serves one request at a time,
2. a snooper whose L1s hit in parallel, which is a much stronger control,
3. a conventional directory with the same RTL and riding disabled,
4. the same directory with an ordered response path, which reopens a bank one
   message earlier.

Fourteen synthetic workloads cover private, streaming, capacity-bound,
uniform, read-heavy, write-heavy, producer-consumer, migratory, falsely
shared, truly shared and mixed traffic. Ratios are means over paired seeds
with 95% confidence intervals.

### Idealized same-line batch model

For a synchronized batch of `n` eligible requests already present at one home
bank, let `T0` be the effective no-rider service interval, from bank service
start through requester completion and bank release. With no competing line
and fixed `T0`, a conventional directory uses `n T0` cycles. RIDE serves the
`n - 1` queued requests one per cycle and then grants the original requester,
using `T0 + n - 1` cycles. The idealized throughput ratio is therefore
`n T0 / (T0 + n - 1)`.

Measured from batch admission, the directory's request responses occur at
`T0, 2T0, ..., nT0`, for mean latency `T0(n + 1)/2`. Under RIDE, the riders
complete at `T0, T0 + 1, ..., T0 + n - 2`, followed by the original requester
at `T0 + n - 1`, giving mean latency `T0 + (n - 1)/2`. These are conditional
service-model expressions, not fits or predictions for the measured workloads:
they exclude arrival-time differences, bank contention, requests that arrive
after the rider set closes, and variation in transaction cost. The result CSVs
retain aggregate rider and transaction counts but not the grant-time batch
size distribution needed to calibrate this model.

## Results (preliminary; V1)

The table compares the conventional directory with the same directory using
RIDE at think time 4. Speedup is conventional-directory cycles divided by
RIDE cycles, so values above one favor RIDE. Intervals are two-sided 95%
Student-*t* intervals over the five paired seeds. The second metric is the
share of false-sharing operations completed as riders. The padded
false-sharing control produced zero riders at every size.

| Cores | Cycle speedup (95% CI) | False-sharing operations served as riders |
|---:|---:|---:|
| 2 | 1.247 (1.239–1.255) | 20.59% (19.60–21.58%) |
| 4 | 1.955 (1.943–1.966) | 58.82% (58.14–59.50%) |
| 8 | 1.959 (1.938–1.980) | 58.83% (58.62–59.04%) |
| 16 | 1.954 (1.931–1.978) | 58.76% (58.60–58.93%) |
| 32 | 1.959 (1.948–1.971) | 58.67% (58.36–58.98%) |

| Cores | Mean request latency, directory → RIDE (cycles) | Latency ratio (95% CI) | RIDE Jain mean (observed min–max) |
|---:|---:|---:|---:|
| 2 | 7.714 → 5.376 | 1.435 (1.423–1.447) | 0.999994 (0.999980–1.000000) |
| 4 | 19.427 → 7.886 | 2.464 (2.442–2.485) | 0.999650 (0.999320–0.999900) |
| 8 | 19.359 → 7.885 | 2.455 (2.439–2.472) | 0.999688 (0.999450–0.999830) |
| 16 | 19.384 → 7.883 | 2.459 (2.441–2.477) | 0.999690 (0.999610–0.999720) |
| 32 | 19.400 → 7.876 | 2.463 (2.454–2.472) | 0.999672 (0.999640–0.999710) |

Mean latency is the average issue-to-response time over all operations. The
latency-ratio interval is paired across seeds; the Jain interval is shown as
the observed seed range, not a confidence interval.

### Locality-Aware comparison (simplified reimplementation)

We also compare RIDE with a simplified reimplementation of Locality-Aware
coherence. PCT is the threshold for how often a private copy was used before
the core stops caching that line privately. This is not the authors'
implementation: our model omits its network and several classifier and
eviction details, so these measurements compare only the two models in this
repository. Ratios are RIDE cycles divided by Locality-Aware cycles, paired by
seed and geometrically averaged over 14 synthetic workloads at think time 4.
The intervals are two-sided 95% Student-*t* intervals across five seed-level
geometric means.

| Cores | PCT | RIDE / Locality-Aware cycle ratio (95% CI) |
|---:|---:|---:|
| 2 | 4 | 1.265 (1.258–1.272) |
| 4 | 4 | 1.398 (1.395–1.402) |
| 8 | 4 | 1.549 (1.541–1.558) |
| 16 | 2 | 1.643 (1.632–1.653) |
| 16 | 4 | 1.704 (1.694–1.715) |
| 16 | 8 | 1.910 (1.900–1.921) |
| 32 | 4 | 1.874 (1.858–1.889) |

The threshold changes the P16 comparison, so we show the three measured
values instead of selecting one. The complete matrix and limitations are
documented in
[`results/locality-analysis.md`](../../platform/directory/results/locality-analysis.md)
and [`locality/README.md`](../../platform/directory/locality/README.md).

### Ordered responses and ownership hold

The extended V1 sweep adds 1,240 rows to the corrected 7,870-row base. For
the ordered response path, we compare `ORDERED=1,RIDE=3` against
`ORDERED=1,RIDE=0`. For the hold comparison, we compare
`HOLD=32,GAP=2,RIDE=3` against `HOLD=0,GAP=0,RIDE=3`; this changes a combined
hold policy and is not an isolated estimate of holding. Ratios are
baseline/candidate cycle counts, geometrically averaged across 14 synthetic
workloads and five paired seeds; intervals are two-sided 95% Student-*t*
intervals across seed-level means.

| Cores | Think | Ordered+RIDE cycle ratio (95% CI) | Hold+RIDE vs RIDE cycle ratio (95% CI) |
|---:|---:|---:|---:|
| 2 | 0 | 1.091 (1.078–1.103) | 1.060 (1.054–1.066) |
| 2 | 4 | 1.046 (1.039–1.053) | 0.999 (0.996–1.002) |
| 4 | 0 | 1.108 (1.102–1.115) | 1.041 (1.040–1.042) |
| 4 | 4 | 1.135 (1.126–1.144) | 0.997 (0.994–0.999) |
| 8 | 0 | 1.184 (1.181–1.187) | 1.041 (1.040–1.043) |
| 8 | 4 | 1.252 (1.244–1.261) | 0.997 (0.992–1.001) |
| 16 | 0 | 1.308 (1.305–1.312) | 1.035 (1.033–1.036) |
| 16 | 4 | 1.393 (1.384–1.402) | 0.997 (0.994–1.000) |
| 32 | 0 | 1.440 (1.436–1.444) | 1.031 (1.030–1.032) |
| 32 | 4 | 1.549 (1.535–1.563) | 0.998 (0.995–1.000) |

RIDE on the ordered path improves cycles in each measured size/think-time
pair. Adding the hold policy to RIDE helps modestly at think time 0, while
think time 4 stays near parity or regresses slightly. The full paired cycle
and latency analysis, plus exact validation scope, is in
[`results/sweep-v1-extended-analysis.md`](../../platform/directory/results/sweep-v1-extended-analysis.md)
and [`results/sweep-v1-extended-provenance.md`](../../platform/directory/results/sweep-v1-extended-provenance.md).

![False-sharing cycle speedup with paired-seed confidence intervals](../figures/ride-speedup.svg)

![Share of operations completed as riders, compared with a padded control](../figures/ride-rider-share.svg)

The mechanism and the measured effect are distinct claims. The simulation
shows that queued same-line requests account for about 59% of operations in
this false-sharing workload at four or more cores; it does not establish that
RIDE improves all workloads or application performance. These measurements
use exact integer cycle counts and the recovered fractional metrics from the
7,870-row five-seed sweep. All 14 integer metrics match the preserved original
for every experiment key; the recovered latency and Jain fields are finite
and in their valid ranges. The original rounded file and the prior
incomplete analysis copy are retained and labeled separately.

The V2 protocol-state diagram is
[`figures/v2-session-path.svg`](../figures/v2-session-path.svg). It documents
the still-experimental session extension, not the V1 results above.

## Physical implementation (V2, WIP)

The completed core-only Nangate45 routes use a 1.2 ns target, 55% requested
utilization, and one typical process corner. The comparison variant enables
both `RIDE=3` and `SESSION=128/LINGER=24`, so it does not isolate the physical
cost of sessions.

| Cores | Configuration | Setup slack / achieved period | Area | Routed wire | Vectorless dynamic / leakage |
|---:|---|---:|---:|---:|---:|
| 8 | `RIDE=0`, sessions off | -187.1 ps / 1.3871 ns | 25,143 µm² | 278,886 µm | 21.4584 / 0.5583 mW |
| 8 | `RIDE=3`, `SESSION=128`, `LINGER=24` | -576.6 ps / 1.7766 ns | 28,482 µm² | 334,753 µm | 23.5251 / 0.6467 mW |
| 16 | `RIDE=0`, sessions off | -651.0 ps / 1.8510 ns | 47,896 µm² | 722,473 µm | 40.6190 / 1.1034 mW |
| 16 | `RIDE=3`, `SESSION=128`, `LINGER=24` | -795.0 ps / 1.9950 ns | 51,419 µm² | 770,368 µm | 42.8847 / 1.1828 mW |
| 16 | `RIDE=3`, `SESSION=128`, `LINGER=24`, explicit lowest-index one-hot rider selector | -732.4 ps / 1.9324 ns | 53,432 µm² | 836,304 µm | 43.7690 / 1.2274 mW |
| 16 | `RIDE=3`, `SESSION=128`, `LINGER=24`, one-hot selector + registered line-bit2 predecode | -795.9 ps / 1.9959 ns | 53,446 µm² | 823,868 µm | 43.7677 / 1.2270 mW |
| 16 | `RIDE=3`, `SESSION=128`, `LINGER=24`, predecode + static per-set/per-word L1 writes | -662.6 ps / 1.8626 ns | 53,079 µm² | 800,364 µm | 44.1161 / 1.2296 mW |
| 16 | `RIDE=3`, `SESSION=128`, `LINGER=24`, static writes + direct full-line match | -667.7 ps / 1.8677 ns | 53,025 µm² | 811,777 µm | 44.0436 / 1.2338 mW |
| 16 | `RIDE=3`, `SESSION=128`, `LINGER=24`, static writes + factored rider-priority selection | -838.0 ps / 2.0380 ns | 53,326 µm² | 873,416 µm | 44.7723 / 1.2347 mW |
| 16 | `RIDE=3`, `SESSION=128`, `LINGER=24`, static writes + bank-local tag match | -664.7 ps / 1.8647 ns | 53,519 µm² | 832,559 µm | 44.4669 / 1.2417 mW |

All ten configurations shown here report zero final detailed-route violations;
none meets
1.2 ns. The additional P16 row is a same-source reproduction of the WIP
lowest-index one-hot rider-selector implementation. It has +32.115 ps hold
slack, a 1.932391 ns slack-adjusted period (517.5 MHz derived), and its
worst setup path runs from `g_bank[3].bank.line[2]` to `req_ready[1]`.
The 1.2 ns target is missed by 0.732391 ns. Its final netlist, DEF, SPEF,
route/timing log, empty DRC report, summary, and checksums are in the
[persistent P16 route archive](../../platform/directory/checkpoint/layout-v2-rider-select-p16/reproduced-route-20270101/README.md).

A registered line-bit2 predecode candidate passed the 207-case replay and a
focused invariant proof, then completed routing with zero final detailed-route
violations. It still misses the target by 795.885 ps, 63.5 ps worse than the
same-source reproduction. Its worst routed path moved to
`g_core[10].l1.out_line[3]` → `g_core[7].l1.cache[0][6]`; it has +20.135 ps
hold slack and 501.031 MHz derived slack-adjusted frequency. Area increased
14 µm² while routed wire fell by 12,436 µm; vectorless total power changed by
−0.00165 mW. This result does not support the predecode as a timing
improvement. The final DEF, SPEF, netlists, route/timing log, empty DRC report,
summary, and SHA-256 manifest are in the
[completed predecode route archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-line-bit2-predecode-20270101/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-predecode-rerun-20270102/README.md).

The paired static per-set/per-word write-decode candidate also completed with
zero final detailed-route violations. Compared with its predecode-only parent,
setup WNS improves by 133.292 ps, while hold slack decreases by 3.669 ps,
area decreases by 367 µm², routed wire decreases by 23,504 µm, vias increase
by 10,364, and vectorless total power increases by 0.35093 mW. The measured
critical path moves to `g_core[1].l1.out_line[2]` → `req_ready[10]`; arrival is
1.6226 ns and required time is 0.9600 ns. It still misses 1.2 ns by
662.593 ps, so the result is an improvement over the paired predecode-only
route, not timing closure. The exact source, completed DEF/SPEF/netlists,
timing/power/routing logs, empty DRC report, summary, and manifest are in the
[static-write route archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-l1-static-write-20270102/platform/directory/checkpoint/v2-wip-l1-static-write-p16-20270102/final-route-20270102/README.md).
These one-corner vectorless estimates are not signoff.

A follow-on direct full-line-match candidate removed the registered bank-side
line-bit2 predecode while retaining static per-set/per-word L1 writes. Its
final route has zero detailed-route violations, +45.698 ps hold slack, and
critical path `g_bank[0].bank.line[2]` → `req_ready[1]` (1.6277 ns arrival,
0.9600 ns required). The slack-adjusted period is 1.867655 ns (535.431 MHz
derived), still 667.655 ps beyond the 1.2 ns target. Against the paired
static-write route, setup is 5.062 ps worse, hold improves by 29.231 ps, area
falls 54 µm², wire rises 11,413 µm, vias rise 842, and vectorless total power
falls 0.06828 mW. This candidate did not improve timing. Its final DEF/SPEF,
netlists, guide, logs, empty DRC report, summary, source lock, and checksums
are in the [direct-line-match archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-direct-line-match-20270102/platform/directory/checkpoint/v2-wip-direct-line-match-p16-20270102/final-route-20270102/README.md).
The empty DRC report is not foundry DRC or LVS; all these single-corner
vectorless results are not signoff.

The priority-factor candidate computes the lowest eligible-request and
stored-rider indices separately, then applies the session closed/open mux.
Its byte-identical replay, directed session/data/policy mutation tests, 10/10
progress mutations, and 524,280 selector-equivalence cases passed. The
matched P16 route completed with wrapper exit 0 and zero final detailed-route
violations. Setup/hold WNS are −837.983/+23.898 ps; the worst path is
`g_core[0].l1.out_line[2]` → `g_core[6].l1.out_type[0]`, with 2.1958 ns
arrival and 1.3578 ns required. The slack-adjusted period is 2.037983 ns
(490.681 MHz derived), missing the 1.2 ns target by 837.983 ps. Compared with
the direct-line-match route, setup is 170.328 ps worse, hold is 21.800 ps
worse, area increases 301 µm², wire 61,639 µm, vias 13,385, and vectorless
total power 0.72961 mW. This selector factoring does not improve timing. The
archive contains the final DEF/SPEF/netlists, route guide/log, synthesis log,
empty DRC report, source lock, summary, exact command, exit status, and
SHA-256 manifest
([priority-factor P16 archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-rider-priority-factor-20270102/platform/directory/checkpoint/v2-wip-priority-factor-p16-20270102/final-route-20270102/README.md)).
The empty DRC report is not foundry DRC, LVS, or signoff.

A bank-local tag-match candidate compared only the address bits above the
power-of-two bank index, relying on the existing top-level filter that routes
requests to their selected bank. The canonical replay, 35/35 session/data/
policy mutations, 10/10 progress mutations, a P4/BANKS4 Yices progress proof,
and exhaustive same-bank comparator checks passed. The matched P16 route
exited 0 and its final detailed-route summary reports zero violations. Setup/
hold WNS are −664.733/+38.775 ps, with 53,519 µm² area, 832,559 µm wire,
309,012 vias, and vectorless dynamic/leakage power of 44.466860/1.241731 mW.
The measured critical path is `g_core[1].l1.out_line[2]` →
`g_bank[0].bank.mem[3][14]` (2.0536 ns arrival, 1.3889 ns required). It misses
the 1.2 ns target by 664.733 ps. Setup improves by 173.250 ps versus the
priority-factor candidate but only 2.922 ps versus direct-line-match; area,
wire, hold, vias, and power do not improve against direct-line-match. This is
not timing closure. The final DEF/SPEF/netlists, route/timing/power logs,
summary, source lock, exit status, and checksums are in the
[bank-local tag-match route archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-bank-local-tag-match-20270102/platform/directory/checkpoint/v2-wip-bank-local-tag-match-p16-20270102/final-route-20270102/README.md).
The empty DRC report is not foundry DRC, LVS, or signoff.

A separately routed grant-ready gating rewrite completed with zero final
detailed-route violations and the same P16 summary metrics as the one-hot
selector row: -732.4 ps setup slack, +32.1 ps hold slack, 1.9324 ns achieved
period, 53,432 µm² area, 836,304 µm routed wire, and 43.7690 / 1.2274 mW
vectorless dynamic / leakage power. Its `final.def`, `final.v`, `net.v`,
`route.guide`, and empty DRC report are byte-identical to the baseline
reproduction; the extracted SPEF differs only in its generated date header.
The rewrite therefore did not change the mapped or physical implementation
and did not improve timing. Its final logs, netlist, DEF, SPEF, summary, and
SHA-256 manifest are in the
[grant-ready P16 archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-grant-ready-20270101/platform/directory/checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/README.md).
Both routes remain one-corner, vectorless experiments; zero detailed-route
violations do not imply LVS or foundry signoff.

For the original P16 RIDE/session row, the worst path is `rst` input to
`req_ready[6]` output through the high-fanout reset tree and L1 arbitration
logic (fanout 480), not the data-merge path. The reported power estimates are
vectorless with fixed activity and are not signoff. Final DEF/SPEF, logs,
per-design hashes, and the machine-readable summary for the earlier P8/P16
routes are archived in the
[matched P8/P16 route checkpoint](../../platform/directory/checkpoint/layout-v2-core-only-p8p16/README.md).

## Limitations and evidence status

All performance results here come from synthetic request streams, a
cycle-accurate model and five seeds; no application-trace result is claimed.
The simulator models blocking L1s and does not model speculative execution,
store buffers or an ISA memory model. The formal proofs fix parameters and use
one symbolic word; the 32-core proof configuration is deliberately tiny.
Parallel snooping is simulation-tested, not inductively proven. The
Nangate45 and ECP5 runs are comparative, out-of-context experiments rather
than signoff. In particular, the ECP5 V1 16-core directory-RIDE build routed
at 35.55 MHz and inferred no BRAM. V2 line sessions, RAM storage, their
multi-seed performance, and 32-core bounded response remain open research
items; they are not evidence for the abstract's V1 claim.
