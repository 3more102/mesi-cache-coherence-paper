# P16 grant-to-ready path optimization experiment

This isolated WIP experiment targets the routed P16 path from
`g_bank[3].bank.line[2]` to `req_ready[1]`. The prior source formed
`ride_bit = riding ? pick : 0`, then formed `gr_valid` as
`riding ? ride_bit : due ? owner_grant : 0`. Because the first branch already
implies `riding`, the experiment drives that branch directly from `pick`:
`gr_valid = riding ? pick : due ? owner_grant : 0`.

The rewrite preserves `ride_bit` for the other consumers. It does not change
the protocol, arbitration priority, rank property, or environment assumptions.
This branch starts from research commit `602719b`.

The 16-case Boolean check passes. The 207-case replay completed with all 207
runs passing, and its output is byte-identical to the canonical
`checkpoint/v2-wip/verify.txt`; the checksummed output is in `replay-207/`.
The full mutation suite detected all 35 injected faults. The complete replay,
mutation output, and exit codes are checksummed in this directory.

A fixed P4 Yices progress-property attempt passed its depth-2 base case, then
timed out during induction at 300 seconds without a counterexample. This does
not prove the candidate's response property. The exact formal input and logs
are in `checkpoint/formal/v2-rider-select-reqready-p4-yices/`.

No physical or timing result is claimed until the regression is complete and a
matched route finishes. The original research branch and `main` are unchanged
by this candidate.
