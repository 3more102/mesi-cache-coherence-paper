#!/usr/bin/env python3
"""Validate a corrected sweep against its preserved rounded source."""
import argparse
import csv
import math
from pathlib import Path

KEYS = (
    "arch", "ports", "banks", "words", "sets", "bus", "hop", "mem",
    "grain", "proto", "hold", "gap", "ride", "ordered", "workload", "seed",
    "think",
)
FLOATS = {"mean_latency", "jain"}


def load(path):
    with Path(path).open(newline="") as f:
        reader = csv.DictReader(f)
        rows = list(reader)
        return reader.fieldnames, rows


def key(row):
    return tuple(int(row[name]) for name in KEYS)


def integer(value, field, path):
    number = float(value)
    if not math.isfinite(number) or not number.is_integer():
        raise ValueError(f"{path}: {field} must be a finite integer, got {value!r}")
    return int(number)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--original", type=Path, required=True)
    p.add_argument("--recovered", type=Path, required=True)
    p.add_argument("--expected-rows", type=int, default=7870)
    a = p.parse_args()
    old_fields, old = load(a.original)
    new_fields, new = load(a.recovered)
    if old_fields != new_fields:
        raise SystemExit("column mismatch")
    if len(old) != a.expected_rows or len(new) != a.expected_rows:
        raise SystemExit(f"row-count mismatch: original={len(old)} recovered={len(new)}")
    old_by_key = {key(row): row for row in old}
    new_by_key = {key(row): row for row in new}
    if len(old_by_key) != len(old) or len(new_by_key) != len(new):
        raise SystemExit("duplicate experiment configuration/seed")
    if old_by_key.keys() != new_by_key.keys():
        raise SystemExit("experiment keys differ")
    compared = [name for name in old_fields if name not in KEYS and name not in FLOATS]
    for k, old_row in old_by_key.items():
        new_row = new_by_key[k]
        for name in compared:
            if integer(old_row[name], name, a.original) != integer(new_row[name], name, a.recovered):
                raise SystemExit(f"integer metric mismatch at {k}: {name}")
        latency = float(new_row["mean_latency"])
        fairness = float(new_row["jain"])
        if not math.isfinite(latency) or latency <= 0:
            raise SystemExit(f"invalid mean_latency at {k}: {latency}")
        if not math.isfinite(fairness) or not 0 < fairness <= 1:
            raise SystemExit(f"invalid Jain fairness at {k}: {fairness}")
    print(f"VALID {len(new)} rows; {len(compared)} integer metrics match; "
          "mean latency and Jain fairness are finite")


if __name__ == "__main__":
    main()
