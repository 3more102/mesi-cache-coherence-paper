# Original V1 P32 response-bound attempt (Yices)

This preserves the text inputs and result metadata from `/tmp/b32`, the
7,870-run continuation's original end-to-end response-bound attempt.

- Command: `python3 formal/run.py --out /tmp/b32 --timeout 7200 --progress --PORTS 32 --SETS 1 --LINE_WORDS 1 --AW 1 --DW 1`
- Solver: Yices through `smtbmc`; the remaining parameters were the script defaults.
- Result: base case passed; induction timed out after 56:41 without a counterexample or proof.
- `sby.log` is byte-identical to the already archived `checkpoint/formal/b32.log`.
- `design.sv`, `job.sby`, and text job metadata preserve the elaborated proof input and timeout state. `SHA256SUMS` records this snapshot.

The generated `status.sqlite` was excluded: it is a tool status database, not a solver checkpoint or reusable proof result. The original and later ABC-PDR timeout attempts remain separate; neither is a completed proof.
