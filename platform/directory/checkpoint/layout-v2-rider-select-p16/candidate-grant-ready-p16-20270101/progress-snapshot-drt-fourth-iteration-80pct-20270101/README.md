# Candidate route checkpoint: fourth DRT iteration at 80%

At capture, the fourth detailed-routing optimization iteration had reached
80% and reported 1,724 intermediate violations. The previous iteration
reported 5,875. These are in-process router counts, not final DRC; the fourth
iteration had not completed at capture.

The route log at this point is preserved as `route.log.snapshot`. Final timing,
DRT, area, utilization, wire, and power remain pending.

The candidate synthesized netlist and global route guide are byte-identical
to the baseline artifacts. Their hashes and references are recorded in
`../progress-snapshot-drt-start-20270101/README.md`; identical files are not
duplicated. The candidate source hash is
`b5865ea601ddc0628d764a4580720c40a0e9d50111d4d74770f7eef8c55c6b71`.
