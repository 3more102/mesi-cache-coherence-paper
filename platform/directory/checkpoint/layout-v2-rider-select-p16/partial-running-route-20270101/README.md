# Partial P16 route snapshot

This archive contains partial artifacts from the first matched P16 route and
its restart. The first attempt's `synth.log`, synthesized `net.v`, intermediate
`route.guide`, and `route.log.snapshot` are preserved. The rerun's synthesis
log and a point-in-time route log are preserved separately as
`synth.log.rerun` and `route.log.rerun-snapshot`. The synthesized netlist and
route guide were byte-identical between attempts, so only one copy of each is
stored.

The first attempt's snapshot captured 70% detailed routing and 5,406
intermediate violations. That attempt later reached 90% with 8,136
intermediate violations, then its temporary work directory was lost when the
sandbox restarted. The rerun's saved log reached the second detailed-routing
optimization iteration at 10% with 5,972 intermediate violations. These are
progress counts, not final DRC results or completed timing reports. The rerun
continues in `/tmp/v2-layout-p16-rider-select`; do not use these snapshots as
the final physical result.

The run used the current WIP `dir_bank.sv` source hash
`7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b` and the
same 1.2 ns target and 55% requested utilization as the archived
ready-factor P16 route. Its final result will be archived separately.
