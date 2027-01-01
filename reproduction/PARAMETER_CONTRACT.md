# MESI supported parameter contract

The original experimental snooping RTL documents 2/4 ports and 2/4 words per
line. It previously did not enforce this contract: an unsupported three-word
line can acknowledge a read at word offset 3 with unknown data. This is an
unsupported-configuration robustness gap, not a discovered coherence bug in a
documented configuration.

The added conditional generate block terminates unsupported simulation
configurations at time zero with an explicit diagnostic. The fallback
elaboration geometry is two words solely for unsupported line sizes, preventing
invalid offset/line-width/memory calculations from obscuring the diagnostic.
No fallback setting is allowed to simulate. The legal geometries' arithmetic,
state transitions, interface and data paths are unchanged. The existing
BUS_CYCLES < 1 clamp to 1 is intentionally preserved.

Run from the repository root:
```sh
bash reproduce_parameter_contract.sh
```

The native Icarus 12.0 test compiles 20 supported configurations (2/4 ports,
2/4 line words, bus cycles -3/0/1/3/6), verifies a reset-memory read and exact
completion latency, and requires 68 unsupported combinations in the declared
test matrix to compile and then exit nonzero at time zero with the precise
diagnostic and no response. This is not exhaustive over all Verilog integer
parameter values; extremely large invalid port widths could exceed tool capacity
before simulation.

To observe the original deficiency, create a temporary RTL snapshot from the
parent commit and run the new testbench on it (the expected nonzero testbench
exit follows an acknowledged unknown response, rather than the new RTL guard):

```sh
git show 2b6d2b47a0b85319810bfb3e8857295dcd032580:reproduction/rtl/mesi_multi.sv > /tmp/mesi-before.sv
iverilog -g2012 -s parameter_contract -Pparameter_contract.LINE_WORDS=3 \
  -o /tmp/mesi-before.sim /tmp/mesi-before.sv reproduction/tb/tb_parameter_contract.sv
vvp /tmp/mesi-before.sim
```

Observed baseline: `RESPONSE ports=2 words=3 bus=3 cycles=3 data=xxxxxxxx`.
This change does not reinterpret original paper measurements. Archived
measurement manifests intentionally retain the historical RTL hash; the new
contract manifest records the exact current RTL and evidence separately.
No synthesis, silicon, or arbitrary invalid-size hardware claim is made.
