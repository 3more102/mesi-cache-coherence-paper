# Eight-interface generic synthesis and gate-level qualification

This additive experiment uses the eight-port snooping RTL qualified by the
exact MESI08 parent (47929f0c5f78a38aa27896ef9801143964a58ebe), without any
RTL modifications. It extends the existing MESI07 generic-synthesis workflow
to eight ports. The original 2/4-port resource reports, measurement manifests
and main/paper remain unchanged.

Each job uses Yosys 0.52 (fee39a3284c90249e1d9684cf6944ffbbcbb8f90):
`chparam`, `synth -top mesi_multi -flatten -noabc`,
`check -assert`, `stat -json`, then rename/export the netlist as a distinct
`mesi_gate` module. All cell types must be generic bit cells; no RTL processes
or abstract memories may remain. The exported Verilog is compiled and run with
native Icarus 12.0. Sequential bit cells are counted by their DFF cell type,
not inferred from cache capacity or a technology-library gate equivalent.

The two testbenches compare every public RTL and synthesized gate output at
the sampled edge (pre-edge ready and complete post-edge output bundle). Their
independent 64-word architectural gold memories update only on completed
accepted writes. The directed sequence explicitly covers seven invalidated
sharers, port-seven dirty data forwarding, upper-port upgrade and conflict
eviction, read and write completion at all eight ports, and an accepted
upper-port busy request intentionally canceled by reset. The random sequence
adds independent round-robin scheduling from observed acceptance, stable
queued offers, four reset episodes, controlled 1,000 active cycles followed
by 120 drain cycles, and architectural read/write checks. Both compare
complete response words and owner association, busy state and conservation.
The random workload is deliberately finite and seeded, not unrestricted
equivalence.

The planned independent negative control changes only the candidate RTL's
invalidation count to two low bits. This deliberate mutant is synthesized,
then its actual gate-level output is required to disagree with the unaltered RTL in
the directed seven-sharer scenario. No fault is attributed to the qualified
eight-port implementation.

## Recorded subset and reproduction

The completed subset is P8/W2/L1 and P8/W2/L3. Native generic counts are
23,640 cells, 4,674 sequential bits, 9,937 mux cells and 18,966 nonsequential
cells for each. Both directed gate replay cases passed: 232 checked edges,
78 accepted requests, 76 completed requests and two intentional reset
cancellations. Both observed seven invalidated copies and all read/write
port masks were `ff`. P8/W2/L6, all P8/W4 cases and the actual synthesized
mutation are **not yet qualified by this recorded subset**.
The two extended randomized gate replays were started but remain pending at
this checkpoint; no random gate evidence is counted here.

To reproduce the recorded directed subset (rather than the ambitious
default full matrix):

```sh
python3 reproduction/eight_port_synthesis/run.py --out /tmp/mesi8-gates --jobs 1 --words 2 --latencies 1 3 --no-mutant --directed-only
diff -u reproduction/eight_port_synthesis/resources.csv /tmp/mesi8-gates/resources.csv
diff -u reproduction/eight_port_synthesis/directed.txt /tmp/mesi8-gates/directed.txt
diff -u reproduction/eight_port_synthesis/cell_types.json /tmp/mesi8-gates/cell_types.json
```

The output directory must be new. The exact native `gate.v`, `stat.json`,
synthesis logs, compiled-replay logs, deterministic resource counts/digests
and host-specific execution times remain available there; timings are not
part of the reproducible hash comparison. The optional `--words`,
`--latencies`, `--no-mutant` and `--directed-only` flags support a shorter
investigative subset and do not establish results for omitted cases.

No area, clock frequency, power, delay, P&R, FPGA/ASIC implementation,
silicon, hardware performance or unbounded equivalence claim is made.
