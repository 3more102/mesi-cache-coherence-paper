# P16 static-write route progress snapshot

Captured from the persistent matched P16 route on 2027-01-02. The route log
shows detailed-route optimization iteration 0 at 90%, with 8,613 violations.
These are intermediate router violations, not final DRC. The OpenROAD run was
still active and final DEF/SPEF/netlists/DRC outputs had not been written at
this checkpoint.

The snapshot preserves the live `route.log`, `route.guide`, synthesized
`net.v`, and `synth.log`. The route guide and source RTL can be cross-checked
against the branch's candidate README and commit.
