# Bounded external-interface transaction and fairness checks

The existing platform formal checks address the original snooping RTL's
2-port defaults and a separate scalable implementation. This additive
experiment expands the **original** `mesi_multi` public-interface monitor
across all four supported port/line geometries and bus latency settings 1,3,6.
It leaves RTL, previous manuscripts and previous evidence unchanged.

The harness tracks grants independently of internal cache state. A registered
accepted mask and owed mask account for completions observed on the public
interface. The assertions check grant legality, one-hot-or-zero grants and
responses, absence of unsolicited/wrong-port responses, one outstanding
transaction, bus busy consistency, event implications and invalidation count
bounds. A per-port continuous-valid monitor checks the number of intervening
grants and a conservative cycle-wait bound. Only the first clock is assumed
reset; all later resets, offers, addresses and data inputs are symbolic. No
assumption preserves a waiting address or data value. There is no payload
correctness assertion here, so the solver may prune irrelevant data logic.

Reproduce from the repository root with Yosys 0.52 and Icarus 12.0:
```sh
python3 reproduction/formal_external/run.py --out /tmp/mesi-formal-new --jobs 2
diff -u reproduction/formal_external/outcomes.txt /tmp/mesi-formal-new/outcomes.txt
python3 reproduction/formal_external/run_native.py | diff -u reproduction/formal_external/native-outcomes.txt -
```
Use a new output directory. The tool returns nonzero on timeout, unexpected
counterexample or undetected mutation; these are not counted as passes.

Actual native SAT: 12 original configurations, depth 12 for latency 1/3 and
18 for latency 6, all no-counterexample. Both deliberate mutants (wrong-port
response and fixed-priority arbitration) yield SAT counterexamples at depth 8.
An independent directed Icarus monitor reaches 36 completions in 40 cycles
under saturated four-port traffic, and detects the same two mutants with
the targeted explanation. Each generated formal job stores source, script,
raw solver log and any counterexample VCD in the selected output directory.

The depth is finite. In particular, some conservative full cycle-wait bounds
exceed the checked depth, so this is **not** a proof of unrestricted fairness,
deadlock freedom, request completion, or all future executions. It does not
prove architectural payload correctness, physical timing, or silicon behavior.
Actual SAT variable/constraint counts are tool-version-specific. The archived
outcomes are for native Yosys 0.52 commit fee39a3284c90249e1d9684cf6944ffbbcbb8f90.
