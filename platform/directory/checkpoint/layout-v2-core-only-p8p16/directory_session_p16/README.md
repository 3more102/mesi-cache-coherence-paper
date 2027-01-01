# P16 RIDE/session route — WIP snapshot

This directory preserves an incomplete snapshot from the still-running
P16 core-only Nangate45 route. The configuration is `PORTS=16`, `RIDE=3`,
`SESSION=128`, and `LINGER=24`, with the common settings and frozen source
hashes recorded in the parent
[route checkpoint](../README.md).

`synth.log` is the completed synthesis log. `route.partial.log` is a copy of
the live OpenROAD detailed-route log captured during optimization; it has no
`RESULT vias_wires done` marker and must not be used for final timing, DRC,
area, or power claims. `SHA256SUMS` verifies both preserved files.

The route process continues in `/tmp/v2-layout-core-p8p16/`. Final DEF/SPEF,
the complete route log, and the completed DRC report will be archived only
after the route finishes. Do not launch a duplicate.
