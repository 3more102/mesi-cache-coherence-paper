# P16 line-bit predecode candidate — WIP

**The physical route is in progress; do not rerun it while active.** This isolated candidate changes the
measured `g_bank[3].bank.line[2]` comparison on the critical path to
`req_ready[1]`. Instead of recomputing that equality from the binary `line[2]`
state, each bank keeps a two-bit one-hot copy, updated on reset and whenever
the bank captures a new line. The other address bits retain their existing
comparisons. Widths with `AW-OFF <= 2` keep the original comparison.

The motivation comes from the archived
[matched P16 baseline](https://github.com/3more102/mesi-cache-coherence-paper/blob/research/directory-coherence-20261231/platform/directory/checkpoint/layout-v2-rider-select-p16/reproduced-route-20270101/README.md), whose critical
path includes the core-14 line match followed by eligibility/rider logic.
The prior grant-ready rewrite was physically neutral, so this candidate targets
the state bit that feeds that comparator rather than repeating the same
expression-level rewrite.

## Evidence before routing

- The 207-case simulation matrix matched `verify.txt` exactly:
  `JOBS=4 bash platform/directory/checkpoint/v2-wip/verify.sh | diff -u platform/directory/checkpoint/v2-wip/verify.txt -`.
- A focused ABC-PDR invariant proof passed for `PORTS=2`, `AW=5`, `OFF=1`,
  `RIDE=3`: the registered one-hot state always matches `line[2]` after reset.
  The checker is `checkpoint/v2-wip/formal/line_bit2_invariant.py`; its
  successful run is archived under `formal/invariant-proof/`.
- The P16 synthesis-only netlist changed: candidate SHA-256
  `d44d86b1777f7962d5957955d485aa99eba27911656424489ca70907b20cc22e`;
  matched baseline SHA-256
  `5613712ffd5209ea8e90f2e5c645aa9374b8894b92f03b281b6c0a64736c7ba8`.
  The mapped difference justifies a physical comparison, but does not establish
  a timing, area, or power improvement. The mapped netlist and synthesis log
  are preserved in `synth/`.

The broader P2 design proof did not complete: the Z3 depth-2 run passed its
base case but failed temporal induction at the generated `owed` assertion;
the ABC-PDR run timed out after 300 seconds at a design-level assertion.
Neither produced a reachable counterexample. These attempts are preserved in
`formal/full-proof-attempt/`. No end-to-end response proof is claimed for this
candidate.

## Active run checkpoint

The route was launched once after confirming no matching OpenROAD process and an
empty output directory. The immutable log snapshot in
`progress-snapshot-placement-1/` was captured at 18:49 UTC during detailed
placement. It contains intermediate placement information only, not final
timing or DRT results. The live `directory_session_p16/` output is mutable and
is excluded from `SHA256SUMS` until the run exits.

## Route command

The active run uses the original matched P16 constraints:

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-predecode-p16-20270101 \
  --jobs 1 --threads 1 \
  --ports 16 --period 1.2 --util 55 --core-only \
  --only directory_session_p16
```

The route must be evaluated against the baseline's 1.2 ns target. Report
setup/hold slack, critical path, area, utilization, routed wire, power and final
DRT only after the route exits successfully. This one-corner flow is not LVS or
foundry signoff.
