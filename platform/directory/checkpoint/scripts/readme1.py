p='README.md'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
i=s.index("> **Work in progress.**"); j=s.index("Everything else in this repository")
s=s[:i]+"""> **Work in progress.** All evidence is being regenerated on RTL revision
> `4e8c70c`. Archived so far: `mutants.txt` (complete) and
> `formal/outcomes.txt` (partial). The simulation matrix, the sweep and the
> physical results are not archived yet. `results/pilot_*.txt` are pilots on
> earlier revisions with one seed, not measurements to cite.

"""+s[j:]
r("| `physical.py`, `results/physical.csv` | Nangate45 mapping, STA and iCE40 routing |",
"""| `physical.py` | Nangate45 mapping, STA and iCE40 routing |
| `layout.py`, `route.tcl`, `pdk.sha256` | Nangate45 place and route with OpenROAD |""")
r("(1b36b27d), Z3 4.13.3,","(1b36b27d), Yices 2.7.0, Z3 4.13.3,")
r("| HOLD, GAP | Bounded ownership hold, described below. HOLD = 0 disables it |",
"""| HOLD, GAP | Bounded ownership hold, described below. HOLD = 0 disables it |
| RIDE | Ride-along service, described below. Bit 0: on store transactions. Bit 1: on load transactions |
| ORDERED | 1 reopens a bank right after its grant. Safe here only because responses to a core stay in order |""")
r("| 8 cores with 4 banks, 16 and 32 cores | **Simulation-tested** only |\n",
"""| 16 cores beyond four two-word lines, 32 cores beyond two one-bit lines, 32 cores with several banks | **Simulation-tested** only |
""")
r("induction, so no depth limit applies, but the parameters are fixed: four\ntwo-word lines, two-bit data and two sets unless stated.",
"""induction, so no depth limit applies, but each proof fixes its parameters.
Most use four two-word lines, two-bit data and two sets. The 32-core proofs
use two one-bit lines that share one set. That is the smallest memory with
an eviction conflict, and it is not a proof for larger memories.""")
r("## Ownership hold\n","""## Ride-along service

Under contention a line crosses the network once per store, and each trip
serves one core. By the time a grant is ready, home holds the newest data,
no other core has a conflicting copy, and other cores are often already
waiting at the same bank for the same line. RIDE completes those accesses
there:

1. Store misses carry their word to home.
2. When the grant for a store is due, each waiting load or store for that
   line is applied to the outgoing data, one per cycle, and answered without
   giving its core a copy. The original requester then gets the line in M.
3. When the grant for a load is due, waiting loads get S copies in the same
   transaction. An E grant becomes S.

The set of riders is fixed on the first grant cycle, so later arrivals cannot
delay the requester. A rider's completion is its linearization point. There
is no predictor, no threshold and no added directory state. An uncontended
access behaves as before.

A lemma proved with the coherence invariants states the service bound: with
bit 0 set, a load or store waiting for a line when a store transaction for
that line starts completes within that transaction.

Costs: store requests carry a word, and the bank gets a merge path. An
upgrade must drop its S copy when it is issued, since riders may write the
line first. The harness caught the first version, which kept that copy.

Combining requests at memory and serving contended words at home are both
established ideas. See [the related work notes](../../research/RELATED_WORK.md)
before describing any part of this as new.

## Ownership hold
""")
open(p,'w').write(s)
