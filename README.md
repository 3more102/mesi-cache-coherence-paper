# Snooping MESI Cache Coherence: Paper and RTL Reproduction

Private working repository for the paper and its simulation artifacts.

- [Reviewed paper (PDF)](paper/MESI_Cache_Coherence_Reviewed.pdf)
- [Editable manuscript (Google Docs)](https://docs.google.com/document/d/1V0sw759i1yqsEA78TuSz8c5Tzapm_TBWOLne44PsJV8/edit), with separate existing access permissions
- [Reproduction instructions](reproduction/README.md)
- [SystemVerilog RTL and testbenches](reproduction/rtl), plus the [original two-interface baseline](reproduction/baseline)
- [Measured CSVs and logs](reproduction/results), including [the matched false-sharing data](reproduction/results/pure_false_sharing.csv)
- [Architecture and result figures, and figure code](reproduction/figures)

## Reproduce the reported results

Run `bash reproduce.sh` from the repository root with Bash, Icarus Verilog 12.0, and standard Unix utilities. The script compares all ten experiment groups with their reference output. Run `(cd reproduction && sha256sum -c SHA256SUMS)` to verify the bundled artifacts.

In the matched scenario with four active interfaces and three-cycle bus service, 64 writes to distinct words took 256 cycles on one cache line and 64 cycles on separate lines. These are simulation results for blocking testbench ports, not measurements of a multicore processor or hardware.

## Additional cycle-level protocol verification

The additive [protocol scoreboard](reproduction/PROTOCOL_SCOREBOARD.md)
checks concurrent offers, exact grant/response and event timing, cache
directory/data, backing memory and mid-transaction reset behavior. Run
`bash reproduce_protocol.sh` for 24 deterministic Icarus runs and six
negative controls that the previous independent suite accepted. Original
RTL and paper measurements are unchanged; these checks are simulation-only.

## Bounded exhaustive transaction coverage

The [finite transaction replay](reproduction/EXHAUSTIVE_REPLAY.md)
enumerates the complete reachable state graph of a declared two-port
action alphabet, then replays each outgoing transition and paired
contention probe from a real RTL reset. Run
`bash reproduce_exhaustive.sh` to regenerate vectors, compare an independent
concrete cache-data model, and replay six Icarus configurations.
This is representative-history finite coverage, not formal RTL equivalence.

## Sustained traffic and cycle accounting

The [external cycle ledger](reproduction/CYCLE_LEDGER.md) compares an
analytically predicted saturated dirty-conflict workload with actual
native cycle traces, then verifies long asymmetric contention, wait bounds,
response/service timing, reset cancellations and event conservation.
Run `bash reproduce_cycle_ledger.sh`; original paper results and RTL are
unchanged. This is synthetic simulation evidence, not processor timing.

## Experimental eight-port snooping extension

The [eight-port qualification](reproduction/eight_port/README.md) expands the
simulation parameter contract from 2/4 ports to 2/4/8, still with 2/4 words per
line and one globally outstanding accepted request. Run
`bash reproduce_eight_port.sh` and `bash reproduce_parameter_contract.sh`.
The original paper data and historical results remain unchanged; the additional
native comparisons do not establish unbounded formal equivalence, timing,
hardware performance or support for other parameters.

## Eight-port generic gate research (qualified subset)

The [eight-port synthesis experiment](reproduction/eight_port_synthesis/README.md)
adds actual generic Yosys netlists and native Icarus comparison for the
initial qualified P8/W2/L1 and P8/W2/L3 cases; broader synthesis and randomized
gate replay are separately scoped as recorded there. This is not technology
mapping or hardware timing evidence.
