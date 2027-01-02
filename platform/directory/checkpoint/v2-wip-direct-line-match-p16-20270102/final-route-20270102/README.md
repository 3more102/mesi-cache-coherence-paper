# Completed P16 direct-line-match route

The matched P16 core-only Nangate45 route completed; the wrapper exited with
status 0. Final detailed routing finished with **0 router violations** in the
7th stubborn-tiles iteration. The empty `drc.rpt` is not foundry DRC, LVS, or
signoff evidence.

At a 1.2 ns target and 55% requested utilization, setup WNS is
−0.667655 ns and hold WNS is +0.045698 ns. The measured max path starts at
`g_bank[0].bank.line[2]` and ends at `req_ready[1]`; data arrival is 1.6277 ns
against 0.9600 ns required. The slack-adjusted period is 1.867655 ns
(535.431 MHz derived), so the target is missed by 667.655 ps. Area is
53,025 µm² at 66% reported utilization; routed wire is 811,777 µm and the
final via count is 302,612. Vectorless dynamic, leakage, and total power
estimates are 44.04357, 1.233781, and 45.27736 mW.

Compared with the paired static-write candidate, direct line matching makes
setup 5.062 ps worse but improves hold by 29.231 ps. Area decreases 54 µm²;
wire increases 11,413 µm and vias increase 842. The total vectorless power
estimate decreases 0.06828 mW. It does not improve setup timing or close the
1.2 ns target. Both runs use the same one-corner flow; power is vectorless.

`route.log` contains the complete router output, including the final zero
violation result and extracted timing/power reports. `drc.rpt` is preserved
as produced (0 bytes). Final DEF, SPEF, post-route and synthesized netlists,
route guide, synthesis log, summary, exact command, source lock, and exit
status are included. Verify the archive with `sha256sum -c SHA256SUMS`.

## Reproduction

The RTL source commit is `f5bada2c586e1e951c2d2eccaae89d75dc6db1d9` on
`experiment/p16-direct-line-match-20270102`. The run used:

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk --openroad /opt/or/usr/bin/openroad \
  --out /mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-staticwrite-directmatch-rerun-20270102 \
  --jobs 1 --threads 1 --ports 16 --period 1.2 --util 55 \
  --core-only --only directory_session_p16
```

The original worktree output path is environment-specific. This is a
completed single-corner physical estimate, not a signoff result.
