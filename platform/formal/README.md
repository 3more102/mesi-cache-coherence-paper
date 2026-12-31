# Formal checks on two MESI implementations

Run `python3 platform/formal/run.py` from the repository root. To select jobs,
append names, for example `control scalable`. The default output goes under
`platform/formal/build/`. Use `--out` for a different scratch directory.
Each selected job replaces its own generated files and SBY work directory.
Run `(cd platform/formal/build && sha256sum -c ../evidence/generated.sha256)`
to compare all seven generated sources to this experiment.

The tested environment used Python 3.12, native Debian Yosys 0.52
(fee39a3284c9, including yosys-smtbmc), SymbiYosys v0.72
(b21f778333efc1e7c33fe22b56d43f87e4f759d4) and Z3 5.5.0 on PATH.
The driver inserts immediate SystemVerilog assertions, assumptions and covers
inside disposable RTL copies. It generates the SBY configurations and one
native Yosys SAT script. Stripping top-level output port directions permits
pruning unused logic while preserving all assertions and their dependencies.
Failure of any required job terminates the regression.

## Results and scope

| Job | Method | Checked configuration and outcome |
| --- | --- | --- |
| control | SBY k-induction, depth parameter 5 | PASS for original mesi_multi with 2 interfaces, 4 sets, 2 words per line, 32-bit words, 6-bit word addresses and BUS_CYCLES=3. All addresses and payloads. |
| word0 | Yosys SAT temporal induction | PASS at induction length 2 for original defaults, unrestricted traffic. The golden 32-bit word is fixed to address 0 only. |
| scalable | SBY k-induction, depth parameter 5 | PASS for mesi_scalable in MESI mode with 2 interfaces, 2 sets, 1 way, 2 words per line, 4-bit words, 3-bit word addresses, BUS_CYCLES=3, MEM_CYCLES=1, round robin. All eight words through a symbolic watch address. |
| scaledcover | SBY cover, depth 15 | All 5 goals reached by step 11, including stall, maximum delay acceptance, dirty peer read/write and eviction with a nonzero golden value. |
| data | SBY BMC, depth 8 | PASS for original RTL at BUS_CYCLES=1, addresses 0, 1, 8, 9 only, each input data word either zero or all ones. Checked steps 0 through 7. |
| cover | SBY cover, depth 8 | All 9 goals reached by step 6 in the data harness, including dirty handoff, eviction, shared upgrade and contention. |
| mutant | SBY BMC, depth 8 | Expected FAIL at step 6 on the memory assertion after removing the dirty eviction write while retaining the writeback pulse. |

The first three results are unbounded in time within their stated parameter
points and assumptions. Neither test traces nor finite abstract exploration
extend these proofs. The unrestricted symbolic word experiment on the full
32-bit legacy array exceeded a 120-second exploration budget. No general
legacy data proof is claimed. No proof here applies to 4 or 8 interfaces,
associativity, alternate protocols or the external mitigation model.

## Assumptions and interpretation

The only explicit assume forces synchronous reset on the first rising edge
and deassertion thereafter. Request fields can change freely, including while
waiting. A fairness guarantee applies to continuously asserted valid. A client
must retain its desired payload until grant to associate that guarantee with
a particular request. Reset interruption and time without clock edges lie
outside this contract. SMTBMC checks assumption satisfiability with presat.
Cover witnesses and the mutation test guard against vacuity for selected
paths. They do not establish that every antecedent fires.

For both designs, two valid copies with a matching line must both be S.
This excludes an E or M owner coexisting with any other valid copy.
The reference word starts at zero and changes on a committed store.
Every valid copy must agree. Memory must agree unless M holds the dirty
version. Checks include refill and returned data. This is a serialized
word-level consistency check, with no speculative processors, independent
instruction streams, reordering model or ISA memory-model proof.

In the original RTL, the distance to idle is zero when idle, left during
snoop and left plus LAT during eviction. The inductive assertions bound it
by 6 and require a unit decrease on every busy edge. A local operation
responds immediately after its acceptance edge. Other operations respond
within 6 subsequent edges. The turn flips to the other interface after a
grant and remains stable between grants. A pending interface can therefore
wait through at most the residual transaction and one competing transaction.
If first observed at edge t, grant occurs by t+13 (6 residual busy edges,
1 competitor grant and 6 more busy edges). These bounds follow from the
proved local properties and the round-robin rule.

On the scaled instance, rank includes the saved refill time for eviction.
It holds during stalls and decreases on every unstalled busy edge. Finite
completion requires sufficiently many unstalled edges, for example infinitely
many unstalled edges if busy persists. No finite wall-clock bound follows
under arbitrary stalls. Variable extra delay is unconstrained.

## Evidence

The evidence directory contains solver summaries, generated-source checksums
and the negative-control VCD. The recorded trace has interface 1 write
0xffffffff to word 8 and then read conflicting word 0. The missing write
leaves memory stale after eviction, despite the writeback pulse. SBY returns
success for this expected failure. The driver requires a trace and a failure
on the intended assertion. Other runs can select different witnesses.
The VCD time axis encodes formal steps and carries no physical timing claim.
