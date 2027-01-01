# Eight-interface experimental snooping qualification

The exact MESI07 parent (52efb6ec92aacbf7293616d5caf295a0cd591910)
rejects `PORTS=8` at time zero because its explicit contract only permits
2 or 4 ports. Inspection of its actual RTL found port-width-parametric request,
response and match vectors, integer round-robin turn/owner and peer counts,
and parameterized loops/arrays. Thus the core datapath itself requires no
modification to exercise eight ports. Only the explicit guard changes to accept
2, 4 or 8 ports. The 2/4 line-word geometry, 64-word backing memory, four sets
per L1, and single globally outstanding accepted request stay the same. Values
outside this declared set still fail closed. This is a bounded experimental extension,
not a discovered valid-configuration defect.

The legacy cycle ledger's private dirty-conflict pairs `p,p+4` overlap for
eight ports; using `p,p+max(4,PORTS)` creates distinct lines in separate L1s
with matching set indices. The independent Python analytical workload model
uses that stride as well. The old two/four-port workload is unchanged.

## Reproduce

Use Icarus Verilog 12.0, Python 3 and Bash (no board needed).

```sh
bash reproduce_eight_port.sh
bash reproduce_parameter_contract.sh
bash reproduce_protocol.sh
bash reproduce_cycle_ledger.sh
bash reproduce.sh
# Optional raw captures in a NEW directory (requires more disk space):
python3 reproduction/eight_port/run.py /tmp/mesi8-data --jobs 2
```

The current contract records 30 legal cases (2/4/8 ports, 2/4 words,
bus -3/0/1/3/6, with the same latency clamp) and 93 selected invalid
combinations (including 7, 9 and 16 ports). Each invalid case must compile and
terminate with the exact requested parameter diagnostic at time zero and no
response. The old `results/parameter_contract.log` and old manifest are
historical evidence retained unchanged; the new gate uses
`results/parameter_contract_8port.log`. Historical manifests containing files
modified in this extension can be checked at their original commits, not
against the revised RTL; use the new SHA256SUMS manifest for this workstream.

The supported eight-port workload matrix is 2/4 words × latency 1/3/6 × seeds
1/173/353, with two independent native checking approaches per combination:

* Internal integer-address directory/data scoreboard: directed E-to-M,
  dirty read, shared upgrade and seven invalidated copies, conflict eviction,
  resets during eviction/snoop, 2500 concurrent randomized cycles, followed by
  complete every-port/address readback. It compares exact grants, response
  timing, all line states, valid tags/words, and backing memory each edge.
  The additional eight-port coverage gate requires all eight ports to complete
  reads and writes, and confirms seven copies invalidated in one transaction.
* Independent Python external ledger: 32 sustained dirty-conflict writes per
  port, 5000 asymmetric concurrent cycles with accepted-request cancellations
  and waiting offers, then complete readback. Its analytical service interval
  is 2L cycles with accept interval 2L+1 and maximum continuous-offer wait
  8(2L+1)-1. Each capture has its own trace and normalized JSON digest.

Four actual RTL mutants are required to be rejected: ignoring upper-four
sharers, truncating the invalidation count to two bits, removing upper-four
arbitration choices, and failing to invalidate upper-four copies. These are
deliberately injected faults, not flaws attributed to the accepted design.

No eight-port unbounded formal proof, synthesized netlist, clock frequency,
FPGA/ASIC mapping, board test, silicon or measured real-world speed is claimed.
Existing bounded 2/4-port formal/synthesis evidence remains scoped to those
original configurations; this work does not alter their archived results.

## Recorded native results

Across the 18 eight-port directory/data scoreboard runs, all passed with
77,370 clock edges, 22,479 accepts, 22,425 completions and 54 intentional reset
cancellations. They performed 2,475,840 line-state checks, 1,797,150 valid-tag
checks, 5,149,220 valid cache-word comparisons, and 4,951,680 backing-memory
and clean-memory invariant comparisons each. All 18 reached seven invalidated
copies and completed reads and writes on all eight ports.

The separate 18 external traces contained 147,047 edges, 40,097 accepts,
39,863 completions, 234 intentional cancellations and 818 canceled offers.
4,608 saturated transactions consumed 35,328 cycles. Maximum measured
continuous wait for latency 1/3/6 was 21/49/91 cycles versus the analytical
23/55/103 bounds; each configuration reached seven intervening grants.
The four injected RTL mutants were detected (two event count, one grant,
one state mismatch). Per-run details and trace/ledger SHA-256 digests are in
`outcomes.txt`.

The 2/4-port prior paper and cycle/scoreboard suites are retained; see
`legacy-regression.txt` for the exact replay outcomes.
