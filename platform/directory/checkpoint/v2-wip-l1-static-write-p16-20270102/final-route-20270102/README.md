# Completed P16 static-write physical route

This is the final archive for the P16 route of source commit
`7bb674f41f1cd582150a4b961ff12026d0b2f86c`. The wrapper exited 0, detailed
route finished with zero violations, and the final `drc.rpt` is zero bytes.
The empty report is not foundry DRC or LVS signoff.

The final path is `g_core[1].l1.out_line[2]` → `req_ready[10]`, with setup
WNS −0.662593 ns and hold WNS +0.016466 ns against the 1.2 ns target. The
derived slack-adjusted period is 1.862593 ns (536.886 MHz). The result remains
662.593 ps over the target and is not timing closure.

The detailed metrics are in `summary.csv`; `source-lock.txt` identifies the
exact RTL revision and hashes. `directory_session_p16/` contains final DEF,
SPEF, netlists, route guide, timing/power/routing log, synthesis log, and empty
DRC report. `SHA256SUMS` covers every archived file except itself.
