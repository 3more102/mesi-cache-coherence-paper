# Rejected P2 liveness proof pilots

These generated proof inputs and induction traces are retained so the failed
approaches are not repeated as if they were successful. They do **not** show
reachable RTL counterexamples: the base cases passed and the induction steps
failed on unconstrained induction states.

- `peer-max-empty-set-p2`: replacing the maximum with an unconditional static
  bound failed the rank assertion when the induction state had no pending
  probe target.
- `peer-max-guarded-p2`: guarding the static bound on a nonempty pending set
  still failed rank induction because a constant upper bound does not encode
  the per-cycle rank decrease.
- `peer-max-extra-margin-p2`: increasing the bound margin did not repair that
  induction obligation.
- `probe-countdown-p2`: a ghost probe countdown did not establish its local
  deadline assertion by induction.
- `top-safety-removed-p2`: omitting top-level safety assertions made the P2
  rank assertion non-inductive. Those properties act as proof strengthening;
  this pilot is not a valid liveness proof decomposition.

Each directory preserves the generated `design.sv`, SBY configuration,
solver log, and induction trace where one was produced. The stable successful
alternative is the exact balanced max tree documented in
`../b32-balanced-peer-max/README.md`.
