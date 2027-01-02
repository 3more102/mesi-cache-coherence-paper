# V2 core-only P4 route

Command: `python3 platform/directory/checkpoint/v2-wip/layout.py --pdk /opt/pdk --openroad /opt/or/usr/bin/openroad --out /tmp/v2-layout-core-p4 --jobs 1 --threads 1 --ports 4 --core-only --only directory_p4 directory_session_p4`

The script used a 1.2 ns target and its default 55% floorplan utilization. Yosys dropped event-observation outputs and `bank_busy`; request/response ports remain. Both designs routed with zero router violations. `results/layout-v2-core-only-p4.csv` contains the summary; full synthesis, route and DRC reports are kept per design. No netlist, DEF or SPEF is archived here.

For the session design (`RIDE=3`, `SESSION=128`, `LINGER=24`), the worst path starts at `g_bank[0].bank.line[0]` and ends at `req_ready[1]`, with -0.0033 ns slack. The baseline P4 path is register-to-register with +0.0050 ns slack. One typical corner only; not signoff.
