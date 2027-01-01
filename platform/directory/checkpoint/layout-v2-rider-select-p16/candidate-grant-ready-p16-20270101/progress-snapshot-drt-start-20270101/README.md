# Candidate route checkpoint: detailed routing started

`route.log.snapshot` is a point-in-time copy taken after OpenROAD logged
`Start 0th optimization iteration`. No detailed-routing iteration had completed
at capture, so this snapshot contains no final violation count or final timing
result. The live output remains in the parent route directory.

The candidate's generated `net.v` and global `route.guide` are byte-identical
to the baseline artifacts. Their SHA-256 values are
`5613712ffd5209ea8e90f2e5c645aa9374b8894b92f03b281b6c0a64736c7ba8` and
`ae1496f95176dec07150989ff08f7590283944a4071f8606c3739d6ee75118e4`,
respectively. The identical files are referenced rather than duplicated in
`../../reproduced-route-20270101/directory_session_p16/`.

The candidate RTL source hash is
`b5865ea601ddc0628d764a4580720c40a0e9d50111d4d74770f7eef8c55c6b71`.
Final timing, area, utilization, routed wire, power, and DRT remain pending.
