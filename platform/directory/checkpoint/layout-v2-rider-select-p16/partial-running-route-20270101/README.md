# Partial P16 route snapshot

This archive contains partial artifacts from the first matched P16 route and
the subsequent reruns. The first attempt's `synth.log`, synthesized `net.v`,
intermediate `route.guide`, and `route.log.snapshot` are preserved. The next
attempt's synthesis log and point-in-time route logs are preserved separately.
The synthesized netlist and route guide were byte-identical between those
attempts, so only one copy of each is stored.

The first attempt's snapshot captured 70% detailed routing and 5,406
intermediate violations. That attempt later reached 90% with 8,136
intermediate violations, then its temporary work directory was lost when the
sandbox restarted. The next attempt's log snapshots captured the second
detailed-routing optimization iteration at 10%/5,972 violations and a later
fourth optimization iteration at 40%/335 violations. These are progress
counts, not final DRC results or completed timing reports.

A subsequent run exited successfully and reported zero final detailed-route
violations, but its temporary output tree was also reaped before the final
artifacts could be copied. The captured metrics and artifact-loss caveat are
recorded in `completed-attempt-capture.md`. The third reproduction is writing
to the persistent sibling directory `../reproduced-route-20270101/`; use its
final files to validate the captured summary.

The run used the current WIP `dir_bank.sv` source hash
`7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b` and the
same 1.2 ns target and 55% requested utilization as the archived
ready-factor P16 route. Its final result will be archived separately.
