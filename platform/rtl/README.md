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
