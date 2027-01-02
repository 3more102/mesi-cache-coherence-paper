# P2 rider-selection WIP proof

SESSION=128, LINGER=24, RIDE=3, RAM=0, P2, default minimal geometry.
The exact balanced peer-max progress property passed both base and induction
with Z3. The generated `design.sv`, SBY inputs, logs, and `SHA256SUMS` are
archived beside this file.

This run proves the configured progress property only. It does not prove RTL
equivalence or replace the V2 simulation matrix.

Reproduce from the repository root:

```sh
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-rider-encoder-p2-z3-corrected \
  --timeout 60 --progress --progress-balanced-peer-max --solver z3 \
  --PORTS 2 --BANKS 1 --LINE_WORDS 1 --SETS 1 --AW 1 --DW 1 --HOP 1 \
  --MEM_CYCLES 0 --SESSION 128 --LINGER 24 --RIDE 3 --RAM 0
```

The RTL input was `checkpoint/v2-wip/dir_bank.sv` SHA-256
`7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b`.
