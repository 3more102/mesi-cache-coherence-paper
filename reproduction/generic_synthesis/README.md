# Generic synthesis and native gate-level replay

This experiment targets the **original** supported two- and four-port
`reproduction/rtl/mesi_multi.sv`, distinct from the directory/RIDE and scalable
architectures. The input RTL and all original paper measurements are unchanged.

Each job uses native Yosys 0.52 (fee39a3284c90249e1d9684cf6944ffbbcbb8f90):
`chparam` sets PORTS, LINE_WORDS and BUS_CYCLES, then
`synth -top mesi_multi -flatten -noabc`, `check -assert` and `stat -json`.
The export is renamed to an independent module and emitted with `write_verilog
-noattr`. All memories and processes are lowered, with only generic single-bit
logic cells. No technology mapping, placement, route, frequency, delay, power,
area or physical hardware measurement is claimed.

Actual native counts (all three bus-latency settings 1/3/6 gave the same counts):

| Ports | Words | Generic cells | Sequential bit cells | Mux cells |
|---:|---:|---:|---:|---:|
| 2 | 2 | 10,297 | 2,814 | 4,504 |
| 2 | 4 | 12,446 | 3,317 | 5,924 |
| 4 | 2 | 14,342 | 3,434 | 6,288 |
| 4 | 4 | 17,696 | 4,441 | 8,474 |

Sequential cells count Yosys cell types containing DFF; other generic cells
are the remainder, not a technology-specific equivalent gate or area.
The four-port/four-word geometry uses 71.9% more generic cells than the
two-port/two-word geometry. Review the full type breakdown and native
netlist SHA-256 values in the machine-readable evidence.

The independent Icarus 12.0 testbench compares all public RTL and synthesized
netlist outputs every evaluated clock, and independently checks an architectural
64-word gold memory, accepted/completed request conservation, busy status,
read and write data, and grant/response association. All 12 combinations
passed the directed dirty-forwarding, local-hit, shared-upgrade, dirty-eviction,
independent-word and busy-reset sequences: 608 checked cycles, 156 accepted
requests, 144 completed requests, 12 reset cancellations. A synthesized mutant
with dirty eviction writeback omitted was rejected with an actual gate output
mismatch. In the extended pseudo-random P2/W2/L1 test, 1050 cycles and 454
completions matched, with 1 accepted reset-cancelled request and 4 resets.

## Reproduce

```sh
python3 reproduction/generic_synthesis/run.py --out /tmp/mesi-synth-new --jobs 2 --random
diff -u reproduction/generic_synthesis/outcomes.txt /tmp/mesi-synth-new/outcomes.txt
tr -d '\r' < /tmp/mesi-synth-new/resources.csv | diff -u reproduction/generic_synthesis/resources.csv -
diff -u reproduction/generic_synthesis/cell_types.json /tmp/mesi-synth-new/cell_types.json
grep '^PASS ' /tmp/mesi-synth-new/p2-w2-l1/random.log | diff -u reproduction/generic_synthesis/random-outcome.txt -
```

The output directory must not exist. The full generated gate netlists, raw
synthesis and simulation logs, cell-type reports and machine-dependent timing
are written there. Neither the directed nor random finite gate replays establish
formal equivalence for every possible input sequence. Exact resource and
netlist hashes are tool-version-specific. The archived resources CSV normalizes line endings to LF only.
