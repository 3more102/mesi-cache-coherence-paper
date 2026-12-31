# Banked directory MESI with concurrent misses

> **Work in progress.** All evidence is being regenerated on RTL revision
> `4e8c70c`. Archived so far: `verify.txt`, `mutants.txt` and
> `formal/outcomes.txt` (69 jobs, before the cross-bank and response-bound
> proofs were added). The sweep and the physical results are not
> archived yet. `results/pilot_*.txt` are pilots on
> earlier revisions with one seed, not measurements to cite.

Everything else in this repository serves one bus transaction at a time and,
in the scalable snooper, one request at a time. This directory adds a design
in which 2 to 32 cores hit locally in parallel and misses to different home
banks overlap, plus a stronger snooping control to compare it with.

| File | Contents |
|---|---|
| `dir_l1.sv`, `dir_bank.sv`, `mesi_directory.sv` | Directory protocol, synthesizable |
| `mesi_snoop_parallel.sv` | Atomic-bus snooper whose L1s hit in parallel |
| `tb_arch.sv` | One self-checking harness and request streams for all designs |
| `verify.sh`, `verify.txt` | Simulation matrix and its reference output |
| `mutations.py`, `mutants.py`, `mutants.txt` | Injected faults and simulation outcomes |
| `formal/` | Instrumentation, proof matrix and outcomes |
| `sweep.py`, `analyze.py`, `results/` | Measurements, tables and figures |
| `physical.py`, `results/physical.csv` | Nangate45 mapping, STA and iCE40 routing |
| `fpga.py` | ECP5 place and route at 2 to 16 cores |
| `layout.py`, `route.tcl`, `pdk.sha256` | Nangate45 place and route with OpenROAD |
| `netlist_sim.py` | Runs routed netlists in the harness and compares them with the RTL |
| `figures.py` | Schematic figures |

## Run

```bash
bash platform/directory/verify.sh | diff -u platform/directory/verify.txt -
python3 platform/directory/mutants.py | diff -u platform/directory/mutants.txt -
python3 platform/directory/formal/matrix.py --out build/formal-dir   # --quick for two cores
python3 platform/directory/sweep.py --out build/sweep.csv            # then diff with results/sweep.csv
python3 platform/directory/analyze.py
python3 platform/directory/physical.py --lib build/typ.lib --out build/dir-phys
```

Tested with Icarus 12.0, Verilator 5.032, Yosys 0.52, SymbiYosys 0.52
(1b36b27d), Yices 2.7.0, Z3 4.13.3, OpenSTA 2.0.17 and nextpnr-ice40 0.9. `physical.py`
checks the same Liberty blob as [the earlier flow](../physical/README.md).

![Structure](results/architecture.svg)

## Protocol

Each core has a direct-mapped L1 with one outstanding miss. Lines interleave
across home banks. A bank owns a slice of the backing store and a full
in-memory directory, and handles one transaction at a time. Up to PORTS
misses are outstanding and up to BANKS are in service.

Messages travel on separate request, probe, reply and response channels.
Each traversal takes HOP cycles. Unloaded clean miss: 2 HOP + MEM + 1 cycles
from issue to fill. A request waits at its L1 until its bank takes it.

| Situation | Handling |
|---|---|
| Dirty eviction | The line moves to a victim buffer, which still answers probes while the PUTM travels |
| PUTM overtaken by another request | A probe takes the buffered data. Home finds a different owner and ignores the stale PUTM |
| Upgrade | Gives up its S copy when issued. The grant always carries data, so a lost race needs no special case |
| Clean eviction | Silent. Sharer information is a superset. An owner that lost its E copy can request the line again |
| Grant racing a later probe | The bank stays closed until the requester acknowledges the fill |
| Probe racing core hits | One wins each cycle. Neither loses two contested cycles in a row |

Stores commit only while no other copy exists and cores block on a miss, so
every location is linearizable in clock order. That gives sequential
consistency for these in-order blocking cores. Nothing here models
speculation, store buffers or an ISA memory model.

| Parameter | Meaning |
|---|---|
| PORTS, BANKS | 2 to 32 cores; power-of-two banks, no more than the number of lines |
| LINE_WORDS, SETS, AW, DW | Powers of two; AW is a word address and sizes the backing store |
| HOP | At least 1 |
| MEM_CYCLES | Charged to every home read not forwarded from a dirty owner, and to writebacks |
| PROTOCOL | 0 MSI, 1 MESI. MOESI is not implemented here |
| GRAIN | Cores per sharer bit. GRAIN = PORTS makes store probes a broadcast |
| HOLD, GAP | Bounded ownership hold, described below. HOLD = 0 disables it |
| RIDE | Ride-along service, described below. Bit 0: on store transactions. Bit 1: on load transactions |
| ORDERED | 1 reopens a bank right after its grant. Safe here only because responses to a core stay in order |

Reset clears all arrays, following the convention of the other designs. That
keeps them in registers. An SRAM version would need an initialization walk.

## Checking

The harness compares every load with a reference memory in commit order,
rejects overlapping conflicting commits, and detects lost, duplicated and
spurious responses. Tiny configurations also check every cached word, single
ownership, home owner and sharer records, and idle home memory each cycle.
Six mid-transaction resets precede each run.

Verification status, using the labels of the research brief:

| Property | Status |
|---|---|
| Data value, single writer, ownership uniqueness, sharer superset, stale PUTM rejection, no lost or duplicated request | **Inductively proven** for every configuration listed as `prove` in `formal/outcomes.txt`, any traffic, unlimited time |
| Bank arbitration bypass bound, bounded probe deferral, bank progress | Component lemmas **inductively proven** for the same configurations |
| Every accepted request is answered within an explicit cycle bound, which excludes deadlock, livelock and starvation | **Inductively proven** for the `bound` configurations, up to 16 cores. Larger sizes are argued from the component lemmas |
| 16 cores beyond four two-word lines, 32 cores beyond two one-bit lines, 32 cores with several banks | **Simulation-tested** only |
| Parallel snooper | **Simulation-tested** only |
| Synthesized netlist equivalence | **Unverified** |

The proof uses one symbolic word that stands for every word. Its only
assumption is one reset cycle at the start. The invariants close under
induction, so no depth limit applies, but each proof fixes its parameters.
Most use four two-word lines, two-bit data and two sets. The 32-core proofs
use two one-bit lines that share one set. That is the smallest memory with
an eviction conflict, and it is not a proof for larger memories.

The progress proof (`formal/progress.svh`) gives each waiting core a
countdown: an upper bound on the cycles until its answer. The countdown must
fall every cycle, whatever the other cores do. With H = HOP, P = PORTS,
B = BANKS, M = MEM_CYCLES, R = P − 1 when riding is built in and 0 otherwise,
and X = HOLD + 2 when holding is built in and 0 otherwise:

- one transaction takes at most T = 4H + (5 + X)B + M + R cycles;
- one request takes at most Q = T + P(T + 1) cycles from its arrival at home;
- a miss with a dirty eviction takes at most 2(H − 1 + Q) + 1 cycles.

The bound is safe, not tight. An idle L1 also accepts an offered request
within two cycles.

Extending this proof exposed a hole in the earlier matrix. SETS was always a
multiple of BANKS, so a victim and the line replacing it shared a home bank.
The cross-bank case is now covered. One auxiliary assertion was too strong
there and was corrected. The RTL did not change.

## Ride-along service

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

![Timing](results/ride-timing.svg)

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

The harness showed the parallel snooper beating the directory on saturated
false sharing. Bus queueing lets an owner complete several hits before it
loses the line, while a directory takes it at once. HOLD lets a new owner
defer probes of the line it just filled for up to HOLD cycles. With GAP set,
it continues only while its hits are less than GAP cycles apart.

This is an evaluation of a known idea, not a new one. Mirage kept a page for
a time window, delayed responses improved lock hand-off, and Lease/Release
bounded holds explicitly. Coarse sharer maps are also established. See
[the related work notes](../../research/RELATED_WORK.md).

A first version gated the hold with a two-bit score trained on whether the
owner gained hits. It was **rejected**: it matched the ungated hold wherever
that hurt, because it ignored the cores left waiting. The commit before the
GAP version contains it and `results/pilot_score_gate.txt` holds the data.

