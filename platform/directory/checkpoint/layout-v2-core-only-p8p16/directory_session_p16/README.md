# P16 RIDE/session route archive (one-corner WIP)

The `PORTS=16`, `RIDE=3`, `SESSION=128`, `LINGER=24` core-only Nangate45 route
completed. Common settings and frozen source hashes are recorded in the parent
[route checkpoint](../README.md).

The route achieved 1.9950 ns against the 1.2 ns target (-0.7950 ns setup
slack), with +0.0399 ns hold slack, 51,419 µm² area, 770,368 µm routed wire,
and zero router violations. Its setup-critical path is `rst` input to
`req_ready[6]` output through the high-fanout reset and L1 arbitration logic;
see the parent report for the path interpretation. This single-corner,
vectorless result is not signoff.

Final `final.def`, `final.spef`, `route.log`, `synth.log`, and the empty
`drc.rpt` are preserved with per-file hashes. `route.partial.log` and
`route.partial-iter3.log` preserve earlier snapshots; the latter ends during
the third optimization iteration at 40%, with 3,985 intermediate violations.
Neither partial snapshot is final evidence. `SHA256SUMS` verifies all seven
artifacts. The route has completed; do not launch a duplicate.
