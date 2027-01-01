# Candidate route checkpoint: fourth DRT iteration at 10%

At capture, the third detailed-routing optimization iteration had completed
with 5,875 intermediate violations, 836,023 um total wire, and 288,018 vias.
The fourth iteration had started and reached 10% with the same interim
violation count. None of these are final DRC or comparable to the baseline's
final route metrics.

The route log at this point is preserved as `route.log.snapshot`. Final timing,
DRT, area, utilization, wire, and power remain pending.

The candidate synthesized netlist and global route guide are byte-identical
to the baseline artifacts. Their hashes and references are recorded in
`../progress-snapshot-drt-start-20270101/README.md`; identical files are not
duplicated. The candidate source hash is
`b5865ea601ddc0628d764a4580720c40a0e9d50111d4d74770f7eef8c55c6b71`.
