# Reproduced P16 rider-selector route

This run reproduces the matched WIP P16 route after the prior completed route's
temporary output directory was reaped before its final artifacts could be
copied. The prior process had exited successfully; the final report values
captured before cleanup are recorded separately in the parent experiment notes,
but its DEF, SPEF, and final netlist were unavailable afterward. Earlier
partial logs remain in `../partial-running-route-20270101/`.

The reproduced run uses the same WIP source hash
`7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b`,
Nangate45 PDK, OpenROAD `26Q4-5229-g4460b8d2ae`, 16 ports, 1.2 ns target,
55% requested utilization, core-only flow, one job, and one thread. Output is
written directly into this archive so it survives temporary-directory
cleanup.

The final timing, routing, area, power, and DRC results will be recorded here
after the flow exits successfully. The flow is one-corner, vectorless, and not
signoff: it does not run LVS or foundry DRC.

## Reproduction command

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out platform/directory/checkpoint/layout-v2-rider-select-p16/reproduced-route-20270101 \
  --jobs 1 --threads 1 \
  --ports 16 --period 1.2 --util 55 --core-only \
  --only directory_session_p16
```
