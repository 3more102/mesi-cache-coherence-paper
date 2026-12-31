#!/usr/bin/env python3
"""Check V2 session matrix completeness and V1-compatible baseline metrics."""
import argparse
import csv
import math
from pathlib import Path

here = Path(__file__).resolve().parent
fields = ("session linger ram arch ports banks words sets bus hop mem grain proto hold gap ride "
          "ordered workload seed think ops cycles mean_latency p50 p99 max_latency jain hits "
          "transactions remote_lookups useful dirty writebacks busy_cycles rides bytes").split()
integer_metrics = ("ops cycles p50 p99 max_latency hits transactions remote_lookups useful dirty "
                   "writebacks busy_cycles rides bytes").split()


def rows(path):
    with path.open() as f:
        return list(csv.DictReader(f))


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("csv", type=Path)
    p.add_argument("--v1", type=Path, default=here.parents[1] / "results/sweep.csv")
    p.add_argument("--ports", type=int, nargs="+", default=[2, 4, 8, 16, 32])
    p.add_argument("--workloads", type=int, nargs="+", default=[3, 13])
    p.add_argument("--seeds", type=int, default=5)
    p.add_argument("--ops", type=int, default=1000)
    a = p.parse_args()
    data = rows(a.csv)
    baseline = rows(a.v1)
    if not data or list(data[0]) != fields:
        p.error("CSV header or data is missing")
    expected = {(session, linger, ram, 2, cores, cores // 2, 4, 16, 4, 2, 8, 1, 1,
                 0, 0, 3, 0, workload, seed, 4)
                for cores in a.ports for session, linger in ((0, 0), (32, 4), (128, 24))
                for ram in (0, 1) for workload in a.workloads
                for seed in range(1, a.seeds + 1)}
    keys = [tuple(int(r[k]) for k in fields[:20]) for r in data]
    if len(keys) != len(set(keys)):
        p.error("duplicate configuration/seed rows")
    missing, extra = expected - set(keys), set(keys) - expected
    if missing or extra:
        p.error(f"matrix incomplete: missing={len(missing)} extra={len(extra)}")
    ram_pairs = {}
    for r in data:
        for name in integer_metrics:
            value = int(r[name])
            if value < 0:
                p.error(f"negative {name}: {r}")
        if int(r["ops"]) != int(r["ports"]) * a.ops:
            p.error(f"wrong operation count: {r}")
        mean_latency, jain = float(r["mean_latency"]), float(r["jain"])
        if not math.isfinite(mean_latency) or mean_latency <= 0:
            p.error(f"invalid mean latency: {r}")
        if not math.isfinite(jain) or not 0 < jain <= 1:
            p.error(f"invalid Jain fairness: {r}")
        pair_key = tuple(int(r[name]) for name in fields[:2] + fields[3:20])
        ram_pairs.setdefault(pair_key, {})[int(r["ram"])] = r
    for key, pair in ram_pairs.items():
        if set(pair) != {0, 1}:
            p.error(f"missing register/RAM comparison for {key}")
        for name in fields[20:]:
            if pair[0][name] != pair[1][name]:
                p.error(f"RAM mismatch in {name}: register={pair[0][name]} RAM={pair[1][name]} key={key}")
    base_index = {
        tuple(int(r[k]) for k in ("arch", "ports", "banks", "words", "sets", "bus",
                                  "hop", "mem", "grain", "proto", "hold", "gap", "ride",
                                  "ordered", "workload", "seed", "think")): r
        for r in baseline
    }
    compared = 0
    if a.ops == 1000:
        for r in data:
            if (int(r["session"]), int(r["ram"])) != (0, 0):
                continue
            key = tuple(int(r[k]) for k in ("arch", "ports", "banks", "words", "sets",
                                            "bus", "hop", "mem", "grain", "proto", "hold",
                                            "gap", "ride", "ordered", "workload", "seed",
                                            "think"))
            v1 = base_index.get(key)
            if v1 is None:
                p.error(f"no V1 comparator for baseline row: {r}")
            for name in integer_metrics:
                if name == "ops":
                    continue
                if int(r[name]) != int(v1[name]):
                    p.error(f"V1 mismatch in {name}: V2={r[name]} V1={v1[name]} key={key}")
            compared += 1
        required_comparisons = len(a.ports) * len(a.workloads) * a.seeds
        if compared != required_comparisons:
            p.error(f"checked {compared} V1 baseline rows, expected {required_comparisons}")
    print(f"PASS {len(data)} rows; exact matrix; {len(ram_pairs)} RAM pairs match; "
          f"{compared} V1-compatible integer-metric matches")


if __name__ == "__main__":
    main()
