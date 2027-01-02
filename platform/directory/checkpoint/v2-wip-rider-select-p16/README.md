# P16 bank rider-selection timing experiment

This is a WIP experiment against the archived P16 ready-factor route. That
route measured -0.8638 ns setup slack at a 1.2 ns target, +0.0176 ns hold
slack, 51,766 µm² cell area, and 776,764 µm routed wire. It is a one-corner,
vectorless result, not signoff.

## Mapped critical path

The final netlist maps the route's startpoint DFF `_53653_` to
`g_core[4].l1.out_line[2]` and endpoint DFF `_52979_` to
`g_core[0].l1.out_line[0]`. The first XOR, `_30182_`, compares the source
request-line bit with `g_bank[3].bank.line[2]` (buffered as `net12114`).
`_30191_` then combines the equality cone with `g_bank[3].bank.riders[4]`
and `g_bank[3].bank.closed`. The remaining cone crosses bank grant/selection
logic and reaches the destination L1 line register. This narrows the path to
same-line eligibility and rider/grant selection; it is not the earlier
reset-to-ready path.

The WIP experiment rewrites the serial rider selection as explicit one-hot
selection and reuses that mask for the grant and GETM handover predicate. The
original descending RTL loop selects the **lowest** set bit because later,
lower-index matches overwrite earlier assignments. The current candidate
preserves that ordering. Its source SHA-256 is
`7b1596ab6329ff9ce51f18665834946343038f491b4b82095721470a6c7e3e1b`.

## Validation status

- Exhaustive selector-model comparison passed for every mask at P2–P16 and
  200,000 masks each at P17/P24/P31/P32.
- The P2 SESSION=128/LINGER=24 Z3 progress proof passed; exact generated input
  and logs are archived in `../formal/v2-rider-select-p2-z3/`. This proves
  that rank property only; it is not an RTL-equivalence proof.
- The P4 default-geometry Yices progress proof passed base and induction in
  77 seconds; its generated input and logs are archived in
  `../formal/v2-rider-select-p4-yices/`.
- Directed session mutations passed for RAM=0 and RAM=1.
- The 207-case replay matched `verify.txt` byte for byte; the complete output
  is archived as `verify-output.txt`. The separate full fault-injection suite
  first stopped at a stale text anchor for `handover-without-store`, before
  completing. The failed harness output is preserved as
  `mutation-anchor-failure.txt`; the anchor now targets `selected_getm`, and
  the corrected suite passed 35/35. Its full output is archived as
  `mutation-suite-output.txt`.
- An earlier highest-index implementation failed exact-output comparison and
  is preserved with its full source, reference/output matrices, and diff in
  `rejected-highest-index/`. It has no physical result and is rejected.

Reproduce the exact-output and fault-injection suites from the repository root:

```sh
cd platform/directory/checkpoint/v2-wip
JOBS=2 bash verify.sh
python3 mutants.py
```

The matched one-corner P16 route's first attempt reached 90% before the
sandbox restarted; its 70% snapshot is preserved in
`../layout-v2-rider-select-p16/partial-running-route-20270101/`. A later route
completed and reported -0.7324 ns setup slack, +0.0321 ns hold slack, 53,432
µm² area, 66% utilization, and zero final detailed-route violations. Its
temporary output tree was reaped before its final netlist, DEF, SPEF, and raw
route log could be archived. A same-source reproduction is now writing
directly into `../layout-v2-rider-select-p16/reproduced-route-20270101/`.
Treat the captured metrics as provisional until they match that persistent
artifact-backed run; the target is not met.

## Intended route command

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out /tmp/v2-layout-p16-rider-select \
  --jobs 1 --threads 1 \
  --ports 16 --period 1.2 --util 55 --core-only \
  --only directory_session_p16
```

Do not report timing closure unless the route completes and improves the
matched baseline without compromising correctness.
