# V1 P32 focused rank/age proof pilot

This experiment tests whether restricting the global ghost rank/age properties
to one core makes the P32 induction tractable. Other local L1 and bank
assertions remain enabled. It is an exploratory slice, not a complete P32
liveness proof.

- Command from the repository root:
  `python3 platform/directory/formal/run.py --out /tmp/b32-focus-core0-120 --timeout 120 --progress --progress-core 0 --solver z3 --PORTS 32 --BANKS 1 --SETS 1 --LINE_WORDS 1 --AW 1 --DW 1`
- Source revision: `c110ee3d5b97c5c6d793e9931b59d998698b73cc`.
- Tools: SymbiYosys 0.52 and Z3 4.13.3.
- Generated-design check: only the core-0 `f_rank` and `age<FK` assertions were
  restricted; the other per-core and per-bank progress assertions remained.
- Result: base case passed. Induction remained at step 0 and timed out after
  120 seconds; no counterexample trace was produced.
- `design.sv`, SBY configuration, job XML, timeout record, and text logs
  preserve the exact input and result. The generated `status.sqlite` and large
  Yosys/SMT model caches were excluded.
- `SHA256SUMS` covers the retained files.

The focused slice did not establish that assertion count was the primary
bottleneck. Do not infer a full P32 result from this run; pursue a different
proof decomposition or stronger local lemmas before another long solver run.
