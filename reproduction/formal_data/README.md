# Bounded data integrity checks for supported snooping configurations

This additive experiment instruments an exact disposable copy of
`reproduction/rtl/mesi_multi.sv`. Original RTL and previous evidence are
unchanged. An arbitrary constant 6-bit watch address selects a word. A ghost
tracks the last completed write at that address from request handshakes and
responses, not the internal update signals. A read response for that word
must match the ghost; a write response must equal its accepted payload.
Every valid cached copy of the watched word must equal the ghost, adjusted
for the write completing on the observed edge. If no dirty owner exists, the
backing memory at that word must equal the same value. Initial reset establishes
zero state. The monitor also checks response association with the captured
request. These are finite formal properties, not an unbounded theorem.

## Actual native Yosys 0.52 outcomes

- Two-port, two- and four-word lines, latency 1, depth 6, every address and
  arbitrary post-initial reset, four per-port symbolic word patterns
  (two unconstrained bits replicated sixteen times). Full 32-bit watched
  word comparisons. Both pass.
- Four-port, two- and four-word lines, latency 1, depth 10: directed
  dirty-eviction/readback schedule with **unrestricted symbolic 32-bit write
  payloads**, unconstrained constant watch address. Store address 0, store
  address 4*LINE_WORDS in the same set, and read original address from port 2.
  Both pass.
- Four-port, four-word lines, latency 1, depth 12: directed sharing schedule.
  Port 0 writes address 0, port 1 reads it (dirty forwarding), upgrades by
  storing address 1, port 2 reads address 0, port 3 reads address 1.
  Payloads are unrestricted symbolic 32-bit words, watched address arbitrary.
  Pass.
- Two deliberate RTL mutants (omit dirty eviction writeback; omit peer
  forwarding) produce actual SAT counterexamples at depth 7, 4 ports,
  4-word lines, unrestricted address and payload, monitored bit lanes
  **0 and 31 only**. The dedicated bit monitor makes no claim about untested
  interior bit lanes.
- Independent native Icarus 12.0: 11 directed full-word transactions covering
  both dirty forwarding and dirty eviction with nonuniform values; original
  passes, both mutants trigger a wrong-data failure.

The four-port directed schedules constrain reset, valid, write and address
signals at exact SAT steps; they do **not** constitute proofs over arbitrary
traffic. Exploratory four-port/four-word all-address/full-word pattern
depth 8 and depth 6 attempts timed out; a depth 8 bit-lane attempt and a
restricted four-address depth 8 attempt also timed out. Such cases remain
unresolved, not passing results. The public-interface protocol monitor from
the prior experiment is separate. This experiment does not prove unbounded
coherence or eventual progress, physical timing, or silicon correctness.

## Reproduction

From the repository root:
```sh
python3 reproduction/formal_data/run.py --out /tmp/mesi-data-new --jobs 1
diff -u reproduction/formal_data/outcomes.txt /tmp/mesi-data-new/outcomes.txt
python3 reproduction/formal_data/run_native.py | diff -u reproduction/formal_data/native-outcomes.txt -
```
Native Yosys 0.52 (fee39a3284c90249e1d9684cf6944ffbbcbb8f90) and Icarus 12.0.
Use a new output folder; increased timeout can be necessary on slower hosts.
The runner produces source copies, exact scripts, log files, SAT size receipts
and mutant counterexample VCDs. A timeout is reported as unresolved, and
cannot count as a pass. Original archived paper results are not modified.
