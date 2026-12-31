# Cycle-accurate MESI protocol scoreboard

This is an additive verification suite for the existing **experimental**
`rtl/mesi_multi.sv` blocking-interface cache model. It does not change the
RTL, original paper, measured experiments or prior result files. It is not
verification of a complete processor, a formal proof, physical synthesis or
hardware timing.

## Reproduce

From the repository root using Icarus Verilog 12.0 and Python 3:

```sh
bash reproduce_protocol.sh
(cd reproduction && sha256sum -c PROTOCOL_SCOREBOARD_SHA256SUMS)
```

The original `bash reproduce.sh` still replays all ten prior experiment
groups. `IVERILOG` and `VVP` can override executable paths.

## Independent reference

The new SystemVerilog checker models complete architectural words, backing
memory and an integer-address directory (whole line identities and per-port
resident sets), not the DUT's tag slices or exact RTL state machine. It
predicts the next round-robin grant from actual stable request offers,
records the accepted tuple, and predicts local response or one/two bus
service intervals. On every clock edge it compares:

* exact one-hot grant/response, busy state and response data;
* ownership/invalidation/writeback/local-hit pulses and invalidated-copy count;
* complete valid tag/state arrays and every valid cache-line word;
* all 64 backing-memory words; clean-line consistency and exclusive ownership;
* stability of every unaccepted request's control/address/data tuple.

The first pre-reset sample is allowed to be unknown, as reset is synchronous;
initialized state and subsequent reset handling are checked. Three directed
mid-transaction reset cases exercise cancellation before dirty eviction,
during a snoop/miss, and after dirty eviction before refill. The model clears
its memory on reset in accordance with the existing experimental RTL,
not a general expectation for real persistent memory.

Directed E→M, dirty forwarding, S upgrade, eviction and all-address readback
are followed by deterministic concurrent traffic. Each of the 24 simulations
uses 2 or 4 ports, 2 or 4 words per line, bus latency 1/3/6 cycles,
and seeds 1/173, with 2,500 generated traffic cycles plus directed tests,
drain and exhaustive readback. Waiting offers remain stable until accepted.
The model remains one globally outstanding accepted transaction.

## Mutation controls

Six deliberately changed **temporary** RTL variants show what the earlier
four-port independent data/invalidation suite does not check. Each must compile,
pass the earlier `tb_independent.sv` default configuration, and fail at an
explicit intended assertion in the new scoreboard (not timeout or compilation
failure). Mutants never modify the checked-in RTL:

1. Returning S instead of E on a private clean miss (STATE).
2. Suppressing the dirty eviction pulse (EVENT).
3. Leaving the dirty victim spuriously valid until refill (STATE).
4. Suppressing the local hit pulse (EVENT).
5. Suppressing the ownership acquisition pulse (EVENT).
6. Failing to clear backing memory on subsequent resets (MEMORY).

The added tests are stronger finite evidence, not proof of every possible
interleaving or supported parameter outside those tested. The original
test suite and all original experiment data remain unchanged.
