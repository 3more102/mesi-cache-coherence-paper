# Candidate route checkpoint: DRT iteration 1 at 20%

At capture, DRT optimization iteration 0 had reported 14,148 violations, and
iteration 1 had reached 20% with the same interim count. These are in-process
router counts, not final DRC. Iteration 0 also logged 842,854 um total wire and
293,028 vias; these measurements are intermediate and must not be compared to
the baseline's final route metrics.

The route log at this point is preserved as `route.log.snapshot`. Final timing,
DRT, area, utilization, wire, and power remain pending.

The candidate synthesized netlist and global route guide are byte-identical
to the baseline artifacts. Their hashes and references are recorded in
`../progress-snapshot-drt-start-20270101/README.md`; identical files are not
duplicated. The candidate source hash is
`b5865ea601ddc0628d764a4580720c40a0e9d50111d4d74770f7eef8c55c6b71`.
