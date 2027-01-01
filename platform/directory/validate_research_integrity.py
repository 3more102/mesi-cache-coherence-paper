#!/usr/bin/env python3
"""Run the archived sweep validators and verify research artifact manifests."""
import hashlib
import json
import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
DATA = Path("platform/directory")


def run(label, *args):
    print(f"== {label} ==", flush=True)
    subprocess.run([sys.executable, *map(str, args)], cwd=ROOT, check=True)


def verify_manifest(path):
    root = path.parent.resolve()
    count = 0
    with path.open() as manifest:
        for line_number, line in enumerate(manifest, 1):
            line = line.rstrip("\n")
            if not line:
                continue
            try:
                expected, filename = line.split("  ", 1)
            except ValueError as exc:
                raise SystemExit(f"{path}:{line_number}: malformed checksum entry") from exc
            relative = Path(filename)
            if relative.is_absolute():
                raise SystemExit(f"{path}:{line_number}: absolute path is not allowed")
            target = (root / relative).resolve()
            try:
                target.relative_to(root)
            except ValueError as exc:
                raise SystemExit(f"{path}:{line_number}: path escapes manifest directory") from exc
            digest = hashlib.sha256()
            try:
                with target.open("rb") as artifact:
                    for chunk in iter(lambda: artifact.read(1024 * 1024), b""):
                        digest.update(chunk)
            except OSError as exc:
                raise SystemExit(f"{path}:{line_number}: cannot read {filename}: {exc}") from exc
            if digest.hexdigest() != expected:
                raise SystemExit(f"{path}:{line_number}: checksum mismatch for {filename}")
            count += 1
    if count == 0:
        raise SystemExit(f"{path}: manifest has no entries")
    print(f"PASS {path.relative_to(ROOT)}: {count} files")


def main():
    run(
        "corrected V1 sweep",
        DATA / "validate_sweep_recovery.py",
        "--original",
        DATA / "checkpoint/raw/sweep-v1-7870-rows-ROUNDED-COLUMNS.csv",
        "--recovered",
        DATA / "results/sweep.csv",
    )
    run(
        "extended V1 sweep",
        DATA / "validate_extended_sweep.py",
        "--csv",
        DATA / "results/sweep-v1-extended.csv",
        "--base",
        DATA / "results/sweep.csv",
        "--seeds",
        "5",
        "--ops",
        "1000",
    )
    run(
        "V2 session matrix",
        DATA / "checkpoint/v2-wip/validate_session_sweep.py",
        DATA / "checkpoint/v2-wip/results/session-sweep-v2-wip.csv",
        "--v1",
        DATA / "results/sweep.csv",
        "--ports",
        "2",
        "4",
        "8",
        "16",
        "32",
        "--workloads",
        "3",
        "13",
        "--seeds",
        "5",
        "--ops",
        "1000",
    )

    manifests = (
        DATA / "checkpoint/raw/SHA256SUMS",
        DATA / "checkpoint/formal/b32-yices/SHA256SUMS",
        DATA / "checkpoint/formal/b32-z3-300/SHA256SUMS",
        DATA / "checkpoint/formal/b32-focus-core0-120/SHA256SUMS",
        DATA / "checkpoint/formal/v2-session128-p2-ram1/SHA256SUMS",
        DATA / "checkpoint/formal/v2-wip-readyfactor-p2/SHA256SUMS",
        DATA / "checkpoint/proto-directory-snapshot-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-core-only-p8p16/directory_p8/SHA256SUMS",
        DATA / "checkpoint/layout-v2-core-only-p8p16/directory_session_p8/SHA256SUMS",
        DATA / "checkpoint/layout-v2-core-only-p8p16/directory_p16/SHA256SUMS",
        DATA / "checkpoint/layout-v2-core-only-p8p16/directory_session_p16/SHA256SUMS",
        DATA / "checkpoint/layout-v2-core-only-p8p16/SHA256SUMS",
        DATA / "checkpoint/layout-v2-readyfactor-aborted-wip-source/SHA256SUMS",
        DATA / "checkpoint/layout-v2-readyfactor-p16/SHA256SUMS",
        DATA / "checkpoint/formal/b32-balanced-peer-max/SHA256SUMS",
        DATA / "checkpoint/formal/proof-decomposition-rejected/SHA256SUMS",
        DATA / "checkpoint/formal/v2-session128-balanced-max/SHA256SUMS",
        DATA / "checkpoint/formal/v2-rider-select-p2-z3/SHA256SUMS",
        DATA / "checkpoint/formal/v2-rider-select-p4-yices/SHA256SUMS",
        DATA / "checkpoint/v2-wip-rider-select-p16/rejected-highest-index/SHA256SUMS",
        DATA / "checkpoint/v2-wip-rider-select-p16/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/partial-running-route-20270101/SHA256SUMS",
        DATA / "checkpoint/formal/v2-rider-select-p32-abcpdr/SHA256SUMS",
        DATA / "checkpoint/formal/v2-rider-select-reqready-p4-yices/SHA256SUMS",
        DATA / "checkpoint/v2-wip-rider-select-reqready-p16/replay-207/SHA256SUMS",
        DATA / "checkpoint/v2-wip-rider-select-reqready-p16/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-post-place-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-pre-drt-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-drt-start-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-drt-30pct-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-drt-iteration1-20pct-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-drt-iteration1-30pct-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-drt-iteration1-80pct-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-drt-second-iteration-complete-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-drt-third-iteration-50pct-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-drt-third-iteration-90pct-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-drt-fourth-iteration-10pct-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-drt-fourth-iteration-80pct-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/progress-snapshot-drt-fifth-iteration-40pct-20270101/SHA256SUMS",
        DATA / "checkpoint/layout-v2-rider-select-p16/candidate-grant-ready-p16-20270101/SHA256SUMS",
    )
    for manifest in manifests:
        verify_manifest(ROOT / manifest)

    status_path = ROOT / "research/status.json"
    with status_path.open() as stream:
        status = json.load(stream)
    ids = [item["id"] for item in status["items"]]
    if len(ids) != len(set(ids)):
        raise SystemExit(f"{status_path}: duplicate status item IDs")
    print(f"PASS research/status.json: {len(ids)} unique items")


if __name__ == "__main__":
    main()
