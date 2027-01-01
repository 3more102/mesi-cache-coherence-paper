# Matched P16 grant-ready candidate route

## Status

The isolated candidate route is running with the same Nangate45 P16 flow and
constraints as the baseline reproduction in
`../reproduced-route-20270101/`. Its output is written directly to this
directory. DRT iteration 0 reported 14,148 intermediate violations; iteration
1 reached 80% with 7,971 intermediate violations in the latest saved log at
`progress-snapshot-drt-iteration1-80pct-20270101/`. Its earlier 20%, 30%, and
the intervening 30% checkpoint remain preserved separately. Iteration 0 also
logged 842,854 um of total wire and 293,028 vias, both intermediate
measurements and not comparable to the baseline's final route. Earlier
post-place, pre-DRT, and DRT-start snapshots remain in their corresponding
`progress-snapshot-*` directories. The synthesized `net.v` and global
`route.guide` match the baseline artifacts byte for byte; their SHA-256 hashes
and references are recorded in the pre-DRT snapshot README, and identical
copies are not duplicated. These interim router counts are not final DRC.
Final timing, area, utilization, routed wire, power, and DRT results remain
pending until the flow exits.

## Candidate and source

This run uses the isolated `experiment/p16-grant-ready-20270101` branch and
tests the grant-ready gating change in `dir_bank.sv`:

```systemverilog
assign gr_valid=riding ? pick : due ? {{(PORTS-1){1'b0}},1'b1}<<src : 0;
```

The source file SHA-256 at launch is
`b5865ea601ddc0628d764a4580720c40a0e9d50111d4d74770f7eef8c55c6b71`.
Its replay and mutation regression passed before routing. This physical run is
not a response-property proof.

## Matched settings

- Nangate45, OpenROAD `26Q4-5229-g4460b8d2ae`
- 16 ports, 1.2 ns target period
- 55% requested utilization, core-only flow
- One job and one thread

## Reproduction command

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out platform/directory/checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101 \
  --jobs 1 --threads 1 \
  --ports 16 --period 1.2 --util 55 --core-only \
  --only directory_session_p16
```

The matching baseline's final metrics and full artifacts are in
`../reproduced-route-20270101/README.md`. Do not infer a candidate timing
improvement until this route finishes and the same final reports are compared.
