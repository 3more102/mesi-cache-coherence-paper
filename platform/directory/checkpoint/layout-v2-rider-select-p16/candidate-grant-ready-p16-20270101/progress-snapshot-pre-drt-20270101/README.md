# Candidate route checkpoint before detailed-routing iterations

`route.log.snapshot` records the candidate OpenROAD log after global-route
guide initialization and before a detailed-routing iteration began. It is a
point-in-time process log, not a final timing or DRC report.

The candidate's generated `net.v` is byte-identical to the baseline netlist,
SHA-256
`5613712ffd5209ea8e90f2e5c645aa9374b8894b92f03b281b6c0a64736c7ba8`.
Its `route.guide` is also byte-identical to the baseline guide,
SHA-256
`ae1496f95176dec07150989ff08f7590283944a4071f8606c3739d6ee75118e4`.
These identical files are not duplicated here; use
`../../reproduced-route-20270101/directory_session_p16/`.

The candidate RTL source hash is
`b5865ea601ddc0628d764a4580720c40a0e9d50111d4d74770f7eef8c55c6b71`.
Final detailed-routing results remain pending in the parent route directory.
