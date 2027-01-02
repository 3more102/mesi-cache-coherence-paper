# Aborted P16 reset-factor route attempt

This attempt was stopped after synthesis and before a routed result because the
layout driver reads RTL from `checkpoint/v2-wip/`, not canonical
`platform/directory/`. The copied `dir_l1.sv` was the unmodified WIP source
(SHA-256 `21ca64864095fcc779ee5feb52e2e9d2087323048f89b043e3a354661d04ae16`),
so this run did not test the reset-factor candidate.

The retained `net.v`, `synth.log`, and partial `route.log` document where it
stopped. There is no final route marker, DEF, SPEF, DRC result, or valid timing
measurement. Do not compare its intermediate slack with the completed route
results. `SHA256SUMS` covers the retained files.
