# Ride-Along Service: Completing Contended Accesses at Home in a Verified Directory Protocol

Draft sections for the manuscript. The editable paper is a Google Doc outside
this repository. RTL, proofs and data are in `platform/directory`.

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
