# Research backlog

Ordered by expected value. Update with `research/status.json`.

1. Give the ownership hold a waiter-aware decision. Home knows how many
   requests queue for the line, which the L1 cannot see. Carry that count in
   the probe and compare with Lease/Release-style fixed leases.
2. Finite directory with recalls. The current directory covers all memory.
3. Critical-word and MEM overlap: start the home read while probes travel.
4. MOESI in the directory, using the owner-forwarding path. Extend the proof.
5. Prove end-to-end response bounds as one property. Extend the proof to the
   parallel snooper and to 4 banks with 8 cores.
6. Trace-driven or RISC-V workloads. All current workloads are synthetic.
   gem5 and PARSEC need large builds and benchmark inputs.
7. SRAM macros and an initialization walk, then OpenROAD placement, clock
   tree, routing and extraction. Current area and timing are pre-layout.
8. Second outstanding miss per core and store buffering. This changes the
   memory model and needs a written specification first.
9. Consolidate the manuscript. Its editable source is a Google Doc outside
   the repository, so the PDF cannot be rebuilt from here.
10. Review and merge the branch stack into main. See `research/BRANCHES.md`.
