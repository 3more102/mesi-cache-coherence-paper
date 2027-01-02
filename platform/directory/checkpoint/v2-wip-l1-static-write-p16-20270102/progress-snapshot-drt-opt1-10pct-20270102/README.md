# P16 static-write route progress snapshot

Captured from the persistent matched P16 route on 2027-01-02. The route log
shows detailed-route optimization iteration 1 at 10%, with 14,988 violations.
These are intermediate router violations, not final DRC. The OpenROAD run was
still active and final DEF/SPEF/netlists/DRC outputs had not been written at
this checkpoint.

`route.log` preserves this progress point. The global-route guide's SHA-256 is
`01583cbd6b2a9874484e115268862730181ed2e4fd8bd94b8d624e9273eaf932`, matching
the guide preserved in the sibling `progress-snapshot-drt-opt0-90pct-20270102/`.
