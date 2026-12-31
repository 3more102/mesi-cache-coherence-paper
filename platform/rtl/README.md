# Serialized scalable snooper

Run `bash platform/rtl/regress.sh` from the repository root with Icarus Verilog
(2012 language mode). Compare stdout with `platform/rtl/scalable.txt`.
The archived model and tests remain independent.

## Parameter contract

| Parameter | Supported values and interpretation |
|---|---|
| PORTS | 2, 4, 8 or 16 request interfaces. Each has a private cache. |
| AW, DW | Positive word address and data widths. AW must exceed log2(LINE_WORDS) and be below 31. Practical AW is small because the backing array has 2^AW words. |
| SETS, LINE_WORDS | Positive powers of two. The experiment uses 1, 2 or 4 words per line. |
| WAYS | 1 or 2. Each cache holds SETS × WAYS × LINE_WORDS × DW bits excluding metadata. |
| BUS_CYCLES, MEM_CYCLES | Positive bus delay, nonnegative memory surcharge. Keep their sum below 2^30. |
| REPL | 0 LRU (exactly tree PLRU for two ways), 1 FIFO, 2 pseudo-random. Invalid ways are preferred. LFSR seed ace1, left shift with taps 15,13,12,10 on each miss. |
| ARB | 0 round robin, 1 fixed lowest port, 2 oldest, 3 promote requests waiting at least PORTS clocks. Cyclic ties except fixed. Age saturates at 65535. Fixed can starve. |
| PROTOCOL | 0 MSI, 1 MESI, 2 MOESI. An O holder retains dirty responsibility on shared reads. An O or S write requires a bus upgrade. |

Port zero occupies the least significant slice. Hold valid, address, write
and data until a rising edge with ready. Ready identifies a grant. There
is one globally outstanding request and no response buffering. Consume
responses on every cycle. A local hit responds on the acceptance edge.
A bus transaction consumes additional BUS_CYCLES + extra_delay cycles
per phase, sampled at acceptance. Add MEM_CYCLES per dirty eviction,
memory fill without peers or dirty read downgrade to clean S. Assert stall
to freeze pending bus phases. It has no effect on local hits or admission.
Synchronous reset cancels work and clears backing memory.

The forwarded pulse counts peer fills only, excluding upgrades. Ownership
counts nonlocal writes, including uncontended cold stores. A writeback
without a response marks eviction. Clean peer data can supply a refill.
Tags retain the set bits for clarity. This is a finite register-array
implementation with no external memory interface or processor speculation.

## Evidence

The first three runs compare every output shared with mesi_multi at every
falling edge. The remaining runs inject variable delays, stalls and
contention. A sequential scoreboard checks responses, every resident
word, clean memory, uniqueness and allowed states after each completion.
A busy reset precedes each run. Each trace uses xorshift32 seeded 341c4d23.
The 25-bit state_pairs field tracks **slot snapshots** between completions,
bit 5×old+new for I/S/E/M/O encoded 0 to 4. These include tag replacements,
omit intermediate eviction steps and do not establish protocol-edge coverage.

Directed controls distinguish all three replacement policies, priority,
age promotion, sampled delay and stall behavior. With four interfaces,
two active writers alternating 64 stores to adjacent words, two ways and
eight words of capacity per interface, a two-word line took 193 clocks
and 64 ownership operations. One-word lines took 70 clocks and two
ownership operations. Two cross-reads check the final data after timing.
This is static granularity with more tags and sets. The directed trace
excludes queueing between requests. The C++ model and RTL have different
test drivers. Population-level agreement is unproven.

## Adaptive RTL experiment

Run `bash platform/rtl/adaptive.sh` against the sibling detector and compare
stdout to `adaptive.txt`. Run `bash platform/rtl/synth_bridge.sh` for the
flattened generic synthesis check. Both commands are independent of the
static suite. The bridge uses two direct-mapped MESI banks, each with its
own backing array. It intentionally trades storage for a simple handoff.
Use power-of-two WORDS >= 2 and at least two backing lines. The experiment
uses AW=4, DW=8, SETS=2, BUS_CYCLES=2, PORTS=WORDS in {2,4,8}.

External admission is round robin. A completed external store changing
writer through a nonlocal ownership operation increments a saturating score
when the new word was absent from the preceding writer's mask and waiting
time reaches GATE. A failed evidence test decrements it. Wait is measured
from continuous valid to external grant, saturating at 255. At score three:

1. Finish the triggering store in the original bank. Lock admission.
2. Read each word through the triggering interface in that bank. Issue an
   ordinary coherent write of each result to the word bank and await its
   response before moving on.
3. Return the triggering response and resume admission. The sticky split bit
   routes every subsequent request for this line to the destination. No
   external observer can access a partially migrated line.

A stale source copy can still evict into its **private** backing array,
which is never consulted again for the split address. This construction
depends on disjoint backing stores and no merge back. It would be unsafe
with shared backing memory without additional invalidation or versioning.
Reset clears both banks and cancels migration. Only external operations
train the monitor. Its traffic input counts nonlocal demand operations and
excludes separate eviction and migration phases. Nonessential monitor
statistics without output fanout can be removed in synthesis.

The disabled control uses identical admission and response sequencing.
Both arms execute 64 saturated stores, one continuously queued stream per
interface. All disjoint writers use distinct words of a single line.
Ownership counts include internal writes. The first four completions include
the entire conversion cost. The true-sharing control repeatedly stores to
one word. Cross-reads and subsequent random requests use a reference array.

| Interfaces | Disjoint cycles, first 4, off → on | Disjoint cycles, 64, off → on | Ownership, 64, off → on | Same-word cycles, 64, off → on |
|---|---|---|---|---|
| 2 | 28 → 40 | 448 → 342 | 64 → 7 | 448 → 448 |
| 4 | 28 → 52 | 448 → 358 | 64 → 11 | 448 → 448 |
| 8 | 28 → 76 | 448 → 390 | 64 → 19 | 448 → 448 |

GATE=255 suppresses migration in all three disjoint traces. These deterministic examples
show short-run losses and long-run gains. There is no statistical inference.
The C++ simulation instead models sector states under shared line tags and
a serialized flush. Its migration costs and capacity differ from this RTL.
The two banks double raw data storage relative to one, adding metadata too.
Yosys 0.52 (fee39a328) with default parameters and ENABLE toggled reported
1928 → 3000 generic cells (+55.6%) and 384 → 676 flip-flops. See
`bridge_cells.txt`. These counts do not measure standard-cell area or
establish the 10% overhead target. There is no formal migration proof.
