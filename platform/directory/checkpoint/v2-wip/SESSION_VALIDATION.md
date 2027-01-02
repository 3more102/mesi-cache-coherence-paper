# V2 session validation, 2027-01-01

## Directed mutation findings

The earlier random data-mutation run reported two survivors:

- `session-keeps-old-owner` leaves `owned[x]` set while the bank has the line
  open at home. This violates the open-session invariant and causes the top
  level's `h_open` assertion to fail.
- `handover-without-store` lets a read use the store-only last-rider handover.
  No stale data was demonstrated; the mutation violates the handover policy
  and can grant an unnecessary modified state.

Both conditions are reachable. Yices BMC produces a counterexample at step 7
for each with four cores, two banks, `SESSION=4`, `LINGER=2`, `RIDE=3`.
The old-owner run also fails the bank-local `!owned[x] && entry==0`
invariant. The read-handover run fails `hand -> request type is GETM`.

## Regression commands and results

Run from this directory with Icarus, Yices and SymbiYosys installed:

```bash
python3 sessions_mutants.py
python3 mutants.py
python3 formal/progress_mutants.py
```

`sessions_mutants.py` directly instantiates the bank and drives two stores to
open a session, followed by a read on that line and a competing different-line
request. It tests the control plus both mutations at `RAM=0` and `RAM=1`.
Observed: controls pass; both mutations are rejected in both RAM modes.

`mutants.py` then runs the data-mutation suite. The two session mutations use
the directed test; the other mutations use the multi-bank testbench.
Observed: **35/35 data/policy mutations rejected**.

`formal/progress_mutants.py` runs bounded checks at depth 40, four cores and
`SESSION=4`. The `unbounded-hold` case uses `HOLD=4`, `GAP=2`, since it is
otherwise not exercised. Observed: **10/10 progress mutations rejected**.
These are bounded mutation results, not proofs that all V2 parameters are
live or starvation-free.

Separate positive proofs of the progress assertions pass for `RAM=0` and
`RAM=1`, four cores, two banks, `SESSION=4`, `LINGER=2`. Both mutant
counterexamples and both control proof logs are archived in the parent
checkpoint's `formal/` directory.

## Still needed

- Run a complete matrix with sessions enabled at 2, 4, 8, 16 and 32 cores.
- Repeat bounded-response proof at `SESSION=128`, `LINGER=24`.
- Extend V2 parameter combinations in the data sweep before claiming a
  release.

## Default-configuration replay

After adding the directed session assertions, `JOBS=2 bash verify.sh` still
matches the archived 207-run output byte for byte. Observed totals:
297,360 operations, 9,979,534 checks, 8,021 stale-writeback cases,
8,021 victim-buffer probes, 3,158 refetches, 27,836 forwarded stores,
278,944 overlapping-bank cycles and 14,943 rides. This replay uses the
default `SESSION=0`; it does not validate active sessions.
