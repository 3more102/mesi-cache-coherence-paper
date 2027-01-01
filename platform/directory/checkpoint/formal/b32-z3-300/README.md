# V1 P32 response-bound attempt (Z3, 300-second cap)

This is the capped alternate-solver attempt on the minimal V1 P32 geometry.
It complements, but does not replace, the earlier Yices and ABC-PDR attempts.

- Command from the repository root:
  `python3 platform/directory/formal/run.py --out /tmp/b32-z3-300 --timeout 300 --progress --solver z3 --PORTS 32 --BANKS 1 --SETS 1 --LINE_WORDS 1 --AW 1 --DW 1`
- Source revision: `eff0ea33c5d89ff04f75dec7a14ccd8d5b588218`.
- Tools: SymbiYosys 0.52 and Z3 4.13.3.
- Result: the base case passed. The induction engine remained at step 0 and
  reached the 300-second timeout. No counterexample trace was produced; the
  response bound is still unproven at P32.
- `design.sv`, the SBY configuration, job XML, timeout record, and text logs
  preserve the generated proof input and outcome. Reusable elaboration scripts
  are retained under `job/model/`.
- The generated `status.sqlite` and large intermediate Yosys/SMT model caches
  were excluded as disposable tool state; the formal source and invariant
  remain in `../../../formal/`.
- `SHA256SUMS` covers the retained files.

Do not treat this timeout as proof of correctness or as a counterexample.
Prefer inspecting/decomposing the rank invariant and proof obligations before
spending another long solver run on the same geometry.
