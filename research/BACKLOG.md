# Research backlog

Ordered by expected value. State is tracked in `status.json`.

1. Reproduce the nearest protocol, Locality-Aware coherence (ISCA 2013), in
   this harness. Without it no claim of improvement over prior work is safe.
2. Atomic read-modify-write operations. Riders already have the merge path,
   but fetch-and-op also needs the old value returned. Then compare with
   far atomics and VAMOs-style prediction.
3. Real applications. All current workloads are synthetic. gem5 and PARSEC
   need large builds and benchmark inputs.
4. Finite directory with recalls. The current one covers all memory.
5. Remove the unblock message only where the network keeps order, and
   measure riding on a network that does not.
6. Prove the parallel snooper, and equivalence of the routed netlists.
7. SRAM macros with an initialization walk. Arrays are registers today, so
   area overstates a real cache and no block RAM is used.
8. Critical-word delivery and starting the home read while probes travel.
9. MOESI in the directory. Extend the proof.
10. A second outstanding miss per core and store buffering. This changes the
    memory model and needs a written specification first.
11. Merge the draft sections into the manuscript. Its editable source is a
    Google Doc outside the repository.
12. Review and merge the branch stack into main. See `BRANCHES.md`.
