# Candidate route checkpoint: DRT iteration 1 at 30%

At capture, iteration 0 had reported 14,148 violations. DRT iteration 1 had
reached 30% and reported 12,116 intermediate violations. Neither count is
final DRC. The earlier 20% checkpoint is preserved in the neighboring
snapshot directory.

The route log at this point is preserved as `route.log.snapshot`. Iteration 0
also logged 842,854 um total wire and 293,028 vias; those are intermediate
measurements and are not comparable to the baseline's final route metrics.
Final timing, DRT, area, utilization, wire, and power remain pending.

The candidate synthesized netlist and global route guide are byte-identical
to the baseline artifacts. Their hashes and references are recorded in
`../progress-snapshot-drt-start-20270101/README.md`; identical files are not
duplicated. The candidate source hash is
`b5865ea601ddc0628d764a4580720c40a0e9d50111d4d74770f7eef8c55c6b71`.
