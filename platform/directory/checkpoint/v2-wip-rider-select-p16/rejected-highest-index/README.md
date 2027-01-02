# Rejected P16 rider-selector experiment

This is an archived, non-equivalent priority-selector attempt. It is preserved
to prevent the failed RTL and its measurements from being mistaken for the
current WIP candidate.

The source is `dir_bank.sv`, SHA-256
`d528f56a7c516d919749e33651aa94cc2d521ae65818506bc401e20b47e6f002`.
`verify-output.txt` contains the complete 207-run output,
`reference-verify.txt` is the V2 WIP reference matrix, and `verify.diff`
records every difference.

All 207 simulations reported PASS, but 50 per-run result rows and the aggregate
metrics differed from the reference. The candidate picked the highest set
`ride_set` bit. The original descending loop overwrote earlier matches and
therefore selected the **lowest** set bit. The exact P2 liveness proof and
directed session tests did not detect this tie-break change; they are not
substitutes for exact workload-output comparison.

The candidate was not routed. Its timing and area are unknown. The live WIP RTL
was corrected to select the lowest set bit before the next simulation replay.
