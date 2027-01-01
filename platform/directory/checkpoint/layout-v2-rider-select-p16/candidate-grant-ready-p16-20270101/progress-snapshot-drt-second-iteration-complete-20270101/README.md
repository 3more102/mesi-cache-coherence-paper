# Candidate route checkpoint: second DRT iteration complete

At capture, OpenROAD had completed its second detailed-routing optimization
iteration. That iteration reported 5,972 violations and 837,727 um total wire,
with 289,518 vias. These are still intermediate results, not final DRC or
comparable final-route PPA. The log then started the third optimization
iteration; no progress percentage for that iteration had been logged yet.

The route log at this point is preserved as `route.log.snapshot`. Final timing,
DRT, area, utilization, wire, and power remain pending.

The candidate synthesized netlist and global route guide are byte-identical
to the baseline artifacts. Their hashes and references are recorded in
`../progress-snapshot-drt-start-20270101/README.md`; identical files are not
duplicated. The candidate source hash is
`b5865ea601ddc0628d764a4580720c40a0e9d50111d4d74770f7eef8c55c6b71`.
