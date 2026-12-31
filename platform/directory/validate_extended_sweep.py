#!/usr/bin/env python3
"""Validate the expanded sweep and prove its V1 prefix is unchanged."""
import argparse
import csv
import importlib.util
import math
from pathlib import Path

here = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("sweep", here / "sweep.py")
sweep = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sweep)
INT_METRICS = (
    "ops", "cycles", "p50", "p99", "max_latency", "hits", "transactions",
    "remote_lookups", "useful", "dirty", "writebacks", "busy_cycles",
    "rides", "bytes",
)


def load(path):
    with path.open(newline="") as stream:
        return list(csv.DictReader(stream))


def planned_keys(seeds):
    expected = set()
    configs = set()
    for change, workloads, thinks in sweep.points():
        config = {**sweep.BASE, **change}
        configs.add(tuple(config.values()))
        prefix = (
            config["ARCH"], config["P"], config["BANKS"], config["L"],
            config["SETS"], config["BUS"], config["HOP"], config["M"],
            config["GRAIN"], 1, config["HOLD"], config["GAP"],
            config["RIDE"], config["ORDERED"],
        )
        expected.update(
            (*prefix, workload, seed, think)
            for workload in workloads
            for think in thinks
            for seed in range(1, seeds + 1)
        )
    return expected, configs


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--csv", type=Path, required=True)
    parser.add_argument("--base", type=Path, default=here / "results/sweep.csv")
    parser.add_argument("--seeds", type=int, default=5)
    parser.add_argument("--ops", type=int, default=1000)
    args = parser.parse_args()

    data = load(args.csv)
    base = load(args.base)
    if not data or list(data[0]) != sweep.FIELDS:
        parser.error("extended CSV header or data is missing")
    keys = [tuple(int(row[name]) for name in sweep.KEYS) for row in data]
    if len(keys) != len(set(keys)):
        parser.error("duplicate extended-sweep keys")
    expected, configs = planned_keys(args.seeds)
    missing, extra = expected - set(keys), set(keys) - expected
    if missing or extra:
        parser.error(f"matrix mismatch: missing={len(missing)} extra={len(extra)}")

    index = dict(zip(keys, data))
    base_keys = [tuple(int(row[name]) for name in sweep.KEYS) for row in base]
    if len(base_keys) != len(set(base_keys)):
        parser.error("duplicate keys in corrected V1 base CSV")
    for row, key in zip(base, base_keys):
        extended = index.get(key)
        if extended is None:
            parser.error(f"missing corrected V1 row from extended output: {key}")
        for field in sweep.FIELDS:
            if row[field] != extended[field]:
                parser.error(f"corrected V1 row changed in {field}: {key}")

    for row in data:
        for name in INT_METRICS:
            if int(row[name]) < 0:
                parser.error(f"negative {name}: {row}")
        if int(row["ops"]) != int(row["ports"]) * args.ops:
            parser.error(f"wrong operation count: {row}")
        latency, jain = float(row["mean_latency"]), float(row["jain"])
        if not math.isfinite(latency) or latency <= 0:
            parser.error(f"invalid mean latency: {row}")
        if not math.isfinite(jain) or not 0 < jain <= 1:
            parser.error(f"invalid Jain fairness: {row}")

    print(
        f"PASS {len(data)} rows; exact {len(configs)}-config matrix; "
        f"{len(base)} V1 rows byte-identical; {len(data) - len(base)} new rows"
    )


if __name__ == "__main__":
    main()
