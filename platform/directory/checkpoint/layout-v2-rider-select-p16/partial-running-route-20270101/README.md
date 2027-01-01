# Partial P16 route snapshot

Captured while the matched one-corner P16 route was still running. The
snapshot preserves `synth.log`, the synthesized `net.v`, the intermediate
`route.guide`, and a copy of `route.log`.

At capture, detailed routing had reached 70% and reported 5,406 intermediate
routing violations. This is progress output, not the final DRC result or a
completed timing report. The route continued in `/tmp/v2-layout-p16-rider-select`;
do not use this snapshot as the final physical result.

The run used the current WIP `dir_bank.sv` source hash
`7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b` and the
same 1.2 ns target and 55% requested utilization as the archived
ready-factor P16 route. Its final result will be archived separately.
