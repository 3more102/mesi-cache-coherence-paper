# P16 line-bit predecode candidate — WIP

**The replacement physical route completed with exit code 0.** This isolated candidate changes the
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

## Completed-attempt status

The original route process has exited and is no longer active. Its wrapper reported
`exit_code=0`, but the live output tree was in a temporary worktree that
disappeared during the sandbox reset before final artifacts were archived. No
route restart occurred. This archive preserves the immutable placement log and
the 50%-DRT snapshot in `progress-snapshot-drt-50pct-20270101/`; the 2,409
violations shown there are intermediate, not final DRC results. The final
DEF, SPEF, netlists, timing, DRC report, route summary, and final tool log were
not recovered. No final PPA or DRC result is claimed for this predecode
candidate.

## Route command

To repeat the matched P16 route without overwriting these snapshots, use a new
output directory under the persistent `/mesi` checkout:

```sh
python3 platform/directory/checkpoint/v2-wip/layout.py \
  --pdk /opt/pdk \
  --openroad /opt/or/usr/bin/openroad \
  --out /mesi/platform/directory/checkpoint/layout-v2-rider-select-p16/line-bit2-predecode-rerun-20270102 \
  --jobs 1 --threads 1 \
  --ports 16 --period 1.2 --util 55 --core-only \
  --only directory_session_p16
```

The original 1.2 ns target still applies. Report setup/hold slack, critical
path, area, utilization, routed wire, power, and final DRT only from the
completed rerun's final outputs. This one-corner flow is not LVS or foundry
signoff.

## Completed replacement route

After checking that no OpenROAD process was running, one replacement attempt
was started with output directed to the persistent `/mesi` checkout. Its
final results and route artifacts are archived in
`../line-bit2-predecode-rerun-20270102/`. Detailed routing completed with zero
violations and an empty final `drc.rpt`. Setup WNS is −0.795885 ns, hold WNS
is +0.020135 ns, area is 53,446 µm², total routed wire is 823,868 µm, and
vectorless total power is 44.99471 mW. The candidate misses the 1.2 ns target;
the final critical path is `g_core[10].l1.out_line[3]` to
`g_core[7].l1.cache[0][6]`. Full measurements, reproduction command, and
comparison with prior P16 results are in the rerun archive README and
`summary.csv`. Earlier progress snapshots remain preserved separately; their
violation counts are intermediate and are not final DRC results.
