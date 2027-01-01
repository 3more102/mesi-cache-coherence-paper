# P4 rider-selection WIP proof

SESSION=128, LINGER=24, RIDE=3, RAM=0, P4, default two-bank geometry.
Yices passed both base case and induction in 77 seconds with the exact
balanced peer-max progress property. The generated design, SBY inputs, and
logs are checksummed in `SHA256SUMS`.

This is a fixed-configuration progress proof, not an RTL-equivalence proof.
The RTL input `checkpoint/v2-wip/dir_bank.sv` had SHA-256
`7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b`.

Reproduce from the repository root:

```sh
python3 platform/directory/checkpoint/v2-wip/formal/run.py \
  --out /tmp/v2-rider-select-p4-yices --timeout 300 \
  --progress --progress-balanced-peer-max --solver yices \
  --PORTS 4 --BANKS 2 --SESSION 128 --LINGER 24 --RIDE 3 --RAM 0
```
