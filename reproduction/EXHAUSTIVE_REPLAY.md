# Complete finite transaction abstraction and native trace replay

This extends the [cycle scoreboard](PROTOCOL_SCOREBOARD.md) with a separate,
host-generated finite state closure and a native SystemVerilog trace reader.
Original RTL, paper figures and measurement results are unchanged. This is
**not formal RTL equivalence**, an exhaustive proof of unrestricted processor
behavior, synthesis, or hardware timing.

## Declared finite scope

* Two native blocking ports, 4 sets per port, line widths 2 and 4 words.
* Single offers: 2 ports × read/write × 3 word addresses (0, 1, and
  4 × line words), 12 actions. The first two addresses share a line at
  different offsets. The third conflicts in the same direct-mapped set
  but has a different tag. Each write has a deterministic value unique
  to its port/address. No arbitrary 32-bit data enumeration.
* Reference state includes each valid direct-mapped resident's full line
  identity/state, all 64 architectural words, all 64 backing-memory
  words and next round-robin selection. Invalid cache payload/tag bits
  are not part of this observable abstraction. The valid cache payload
  is determined by the architectural words.
* Breadth-first exploration starts at reset and checks all 12 outgoing
  actions at every discovered reference state, including repeated states,
  until no new state exists. This reaches **2,025** distinct canonical
  states at maximum shortest-history depth 8 for each line width. The
  complete closure includes **24,300** single-action transition edges.
* A separate concrete model uses explicit cache-line data copies and
  backing memory, not global architectural data during the transition.
  It confirms the abstract model's response, events and state/data
  invariants for each edge and the contention probes.
* At every reference state, test two paired simultaneous-offer patterns:
  port 0 writes word 0 versus port 1 reads word 1; and port 0 writes
  conflicting-line word versus port 1 writes word 0. Both offers must
  remain stable until each accepted; predicted grant is the current
  round-robin selection. This adds **4,050** paired probes per width.

## Native replay

Each case drives an actual RTL reset, the stored shortest representative
prefix for its source state, and the outgoing action or two-offer probe.
No RTL state forcing or direct deposit. The test checks exact grant/response,
service intervals, busy state, data and event pulses on every execution,
then complete final states, valid tags/line words, backing memory and
round-robin turn. It verifies no extra capture while busy and held offer
stability across paired grants.

This checks 28,350 representative traces and 165,456 executed actions per
configuration. The model state set is complete only for the declared
action alphabet. Native RTL replay covers each graph edge through a
representative history, not every equivalent history or hidden RTL state.
The existing concurrent randomized scoreboard remains complementary.
No claim of complete MESI protocol formal verification is made.

Run from the repository root (Python 3 with Icarus Verilog 12.0):

```sh
bash reproduce_exhaustive.sh
(cd reproduction && sha256sum -c EXHAUSTIVE_REPLAY_SHA256SUMS)
```

The runner regenerates both deterministic vector files locally and checks
their byte digests in the reference log; no large vector dump is checked in.
It runs native replay at bus latency 1/3/6 for both line widths and compares
result counters with the archived reference. Four temporary compiled
mutants must fail at intended response/event/grant/data assertions.
`IVERILOG` and `VVP` override tool paths. Runtime depends on host speed;
this complete finite replay is slower than the earlier random suite.

The two original replay scripts remain unchanged:
`bash reproduce.sh` (paper experiments) and
`bash reproduce_protocol.sh` (cycle scoreboard).

Model depth histogram in the reference log lists newly discovered states by
shortest history length; the transition class key is (local-hit, dirty-victim
eviction, dirty-peer read, invalidated-peer count). The two widths share
the same projected graph cardinalities under this selected alphabet, not a
claim that the unrestricted RTL state spaces are identical.
