# Candidate route checkpoint: post-place setup repair

This is a point-in-time snapshot from the matched P16 candidate route. It
contains the generated `net.v`, completed `synth.log`, and a copy of the
actively written `route.log` at capture time. The checksum manifest covers all
three files.

At capture, OpenROAD was in placement/setup repair. The log reported 3,255
setup-violating endpoints, WNS -0.933 ns, and TNS -1,965.4 ns, with
`req_ready[2]` as the worst endpoint. These are intermediate setup-repair
metrics, not final routed timing or DRC. Detailed routing had not yet started
in this snapshot. The parent route directory continues to receive the live
outputs; do not substitute this snapshot for final reports.

The source is the isolated grant-ready candidate at SHA-256
`b5865ea601ddc0628d764a4580720c40a0e9d50111d4d74770f7eef8c55c6b71`.
