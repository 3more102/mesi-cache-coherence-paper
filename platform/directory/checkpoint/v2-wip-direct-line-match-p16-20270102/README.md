# P16 direct-line-match physical checkpoint

The isolated candidate branch is
[`experiment/p16-direct-line-match-20270102`](https://github.com/3more102/mesi-cache-coherence-paper/tree/experiment/p16-direct-line-match-20270102).
Its source commit is `f5bada2c586e1e951c2d2eccaae89d75dc6db1d9`; the completed
route archive, exact command, source lock, final DEF/SPEF/netlists, logs,
summary, and SHA-256 manifest are in the
[final-route archive](https://github.com/3more102/mesi-cache-coherence-paper/blob/experiment/p16-direct-line-match-20270102/platform/directory/checkpoint/v2-wip-direct-line-match-p16-20270102/final-route-20270102/README.md).

The wrapper exited 0 and final detailed routing reported zero violations.
The empty DRC report is not foundry DRC, LVS, or signoff. Setup WNS is
-0.667655 ns, hold WNS +0.045698 ns, area 53,025 µm² at 66% reported
utilization, routed wire 811,777 µm, 302,612 vias, and vectorless
dynamic/leakage/total power 44.04357/1.233781/45.27736 mW. The measured path
is `g_bank[0].bank.line[2]` → `req_ready[1]`; the slack-adjusted period is
1.867655 ns (535.431 MHz derived), missing the 1.2 ns target by 667.655 ps.
This follows the static-write route, makes setup 5.062 ps worse, and does not
close timing.

Checksummed progress snapshots from intermediate iterations are retained
separately on the candidate branch and are not final DRC evidence.
