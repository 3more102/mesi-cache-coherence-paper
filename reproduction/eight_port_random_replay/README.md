# Eight-interface gate replay follow-up
Additive follow-up to exact MESI09 commit 39ccf91cb017de78175ebdd62da01934b34d33aa / tree 32fd192c087fcda13a72b08ebf999aea0ab78f5a. Original RTL, synthesis source, historical resource and directed manifests unchanged.

The prior partial matrix had actually completed P8/W2/L3 native randomized replay after publication. A fresh native compile and replay from the exact retained gate exports completed exit 0 and reproduced the archived two-line native log byte-for-byte. The archival native Icarus 12.0 log and hash binding are retained separately. The gate bytes match the exact recorded MESI09 netlist digest; the RTL and testbench bytes were independently compared with the local checkout whose Git tree exactly matches the published tree.

Result: seed 1, 1120 cycles, 248 grants, 245 completions, 3 accepted reset cancels, 32 waiting-offer cancels, 4 resets, 7 hits, 44 writebacks, 186 ownership events, 106 invalidation events, maximum 3 copies invalidated, read and write masks ff. The testbench compares every public gate and RTL sampled output and independently checks 64-word architectural gold memory, request ownership, round-robin arbitration, busy and conservation.

The fresh P8/W2/L1 full 1,120-cycle bench compiled successfully but reached the explicit 600-second native VVP cap (exit 124, no terminal output). It is not qualified, and the absence of emitted mismatches is not evidence of correctness. See p8-w2-l1-timeout.json.

The additional script reuses previously synthesized gate files only if the exact hashes match the parent resource table. It compiles locally with native Icarus and retains raw compile/replay logs with an explicit timeout. An actual modified-netlist file (one appended comment) was rejected before creating the requested output directory; this is an integrity control, not a simulator-detected functional mutation.

Reproduce with existing exact parent gate exports:
```sh
python3 reproduction/eight_port_synthesis/run.py --out /tmp/mesi8-gates --jobs 1 --words 2 --latencies 1 3 --no-mutant --directed-only
python3 reproduction/eight_port_random_replay/replay.py --gates /tmp/mesi8-gates --out /tmp/mesi8-random --latencies 3 --jobs 1
```
Only L3 is newly qualified by this follow-up. The two identical L3 executions are repeatability evidence, not independent workload coverage. Finite seeded verification only. No claim of unrestricted equivalence, physical hardware, PPA, synthesis at W4/L6 or full matrix qualification.
