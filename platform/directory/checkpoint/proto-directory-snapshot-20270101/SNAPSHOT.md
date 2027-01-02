# Prototype snapshot from `/proto/directory`

Captured on 2027-01-01 as a byte-for-byte archival copy of the current
`/proto/directory` tree. This source was not a Git checkout, so it had no
source commit to record. `SHA256SUMS` records each copied file.

The snapshot preserves the prototype RTL, testbench, scripts, formal and
mutation artifacts, Locality-Aware prototype, physical-design sources,
results, reports, and SVGs as they existed at capture time. It is deliberately
separate from the canonical `platform/directory` sources and is WIP evidence;
do not substitute it for the verified V1 or V2 trees.

All 39 regular source, report, and data files were byte-compared against the
source path after copying. Only `__pycache__` directories and `.pyc` files
were omitted as disposable compiled Python bytecode. No prior evidence was
overwritten.
