# MESI RTL paper: reproducibility bundle

This package contains the original two-interface RTL and its checked experiments
under `baseline/`, plus a parameterized two-/four-interface snooping extension.
The interfaces are blocking testbench ports, not complete processor cores. Each
port has a private four-set direct-mapped cache and the same two-word line size.
All ports share one centralized arbiter and at most one accepted transaction in
flight.

## Replay with Icarus Verilog 12.0

From Bash or WSL:

```sh
bash run_baseline_equivalence.sh | diff -u results/equivalence.log -
bash run_scale.sh | diff -u results/scaling.csv -
bash run_independent.sh | diff -u results/independent.log -
bash run_negative_controls.sh
```

The differential runner compares simulation output, not all possible behaviors.
The scaling CSV has 12 measured conditions: ports = 2/4, bus service = 1/3/6
cycles and layout = 0 (separate lines) or 1 (shared two-word line). Each
condition has 64 stores and excludes warm-up and final reads. With four ports,
two writers use each word in the shared-line case; it is not pure false sharing.
`invalidation_events` counts bus transactions with a peer discard, whereas
`invalidated_copies` counts the discarded copies separately. `total_wait`
sums offer-to-acceptance cycles over 64 requests.

The independent four-port suite verifies extended MESI ownership and a
round-robin wrap, then runs a deterministic 1,200-operation mixed trace and
full address readback on two distinct ports. The negative controls exercise
stale forwarding, a collapsed peer-invalidation count and fixed priority.
There is no formal proof, synthesis, or hardware timing claim.

Figure sources are included. Run `python render_scaling.py` with NumPy/Matplotlib
available for Figure 4 (the script reads the bundled measured CSV).

## Pure false sharing: four independent writers and four-word lines

`bash run_pure_false_sharing.sh | diff -u results/pure_false_sharing.csv -`
replays the matched layout experiment with LINE_WORDS=4. Each writer
addresses a different word. In the same-line case addresses are 0–3; in the
separate-lines case they are 0, 4, 8 and 12 (for four writers). The final
test reads each written word through each active interface. The counters
happen to match the two-word-line sweep; only the new same-line layout
at four interfaces removes true sharing. The width change also changes
cache capacity and is not a standalone capacity study.

`bash run_independent_wide.sh | diff -u results/wide_independent.log -`
checks the independent model and all 64 addresses at four-word line width.
