# Banked directory MESI with concurrent misses

> **Work in progress.** Ride-along service (`RIDE`) was added after the last
> complete proof run. Its proofs, fault injection, full sweep and physical
> runs are not finished. `verify.txt`, `mutants.txt`, `formal/outcomes.txt`,
> `results/sweep.csv` and `results/physical.csv` are not archived yet, and the
> statuses below describe the target, not the current commit. Only the pilot
> data in `results/` exists so far.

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
(1b36b27d), Z3 4.13.3, OpenSTA 2.0.17 and nextpnr-ice40 0.9. `physical.py`
checks the same Liberty blob as [the earlier flow](../physical/README.md).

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
| Upgrade loses a race | The probe invalidates the S copy. The grant always carries data, so the store completes |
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
| End-to-end deadlock and starvation freedom | **Argued** below from those lemmas, not machine-checked as one property |
| 8 cores with 4 banks, 16 and 32 cores | **Simulation-tested** only |
| Parallel snooper | **Simulation-tested** only |
| Synthesized netlist equivalence | **Unverified** |

The proof uses one symbolic word that stands for every word. Its only
assumption is one reset cycle at the start. The invariants close under
induction, so no depth limit applies, but the parameters are fixed: four
two-word lines, two-bit data and two sets unless stated.

Progress argument: a waiting request is bypassed fewer than PORTS times. An
open transaction advances every cycle except while a probe waits at an L1.
That wait ends, because a hold is timed and restarts only on a fill, probes
from different banks rotate, and the core cannot win twice in a row.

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

