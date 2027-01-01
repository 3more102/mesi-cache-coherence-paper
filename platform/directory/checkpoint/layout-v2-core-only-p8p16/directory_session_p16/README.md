# P16 RIDE/session route — WIP snapshot

This directory preserves an incomplete snapshot from the still-running
P16 core-only Nangate45 route. The configuration is `PORTS=16`, `RIDE=3`,
`SESSION=128`, and `LINGER=24`, with the common settings and frozen source
hashes recorded in the parent
[route checkpoint](../README.md).

`synth.log` is the completed synthesis log. `route.partial.log` preserves an
earlier detailed-route snapshot; `route.partial-iter3.log` is newer and ends
during the third optimization iteration at 40%, with 3,985 intermediate
violations. Neither contains `RESULT vias_wires done`, and neither may be used
for final timing, DRC, area, or power claims. `SHA256SUMS` verifies all three
preserved files.

The route process continues in `/tmp/v2-layout-core-p8p16/`. Final DEF/SPEF,
the complete route log, and the completed DRC report will be archived only
after the route finishes. Do not launch a duplicate.
