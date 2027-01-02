#!/usr/bin/env python3
"""Validate the Locality-Aware sweep and compare it with V1 RIDE."""
import argparse
import csv
import importlib.util
import math
import os
from pathlib import Path
import statistics

here = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("sweep", here.parent / "sweep.py")
sweep = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sweep)
T95_DF4 = 2.7764451051977987
PCTS = {2: (4,), 4: (4,), 8: (4,), 16: (2, 4, 8), 32: (4,)}
INT_METRICS = (
    "ops", "cycles", "p50", "p99", "max_latency", "hits", "transactions",
    "remote_lookups", "useful", "dirty", "writebacks", "busy_cycles",
    "rides", "bytes",
)
V1_KEY = tuple(sweep.KEYS)


def load(path):
    with path.open(newline="") as stream:
        return list(csv.DictReader(stream))


def seed_geomean_ci(values):
    if len(values) != 5:
        raise ValueError(f"expected five paired seeds, got {len(values)}")
    mean = statistics.mean(values)
    half = T95_DF4 * statistics.stdev(values) / math.sqrt(5)
    return mean, mean - half, mean + half


def speedup(local_rows, ride_rows, workloads):
    per_seed = []
    for seed in range(1, 6):
        log_ratios = []
        for workload in workloads:
            local = local_rows[(workload, seed)]
            ride = ride_rows[(workload, seed)]
            log_ratios.append(math.log(int(local["cycles"]) / int(ride["cycles"])))
        per_seed.append(math.exp(statistics.mean(log_ratios)))
    return seed_geomean_ci(per_seed)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--locality", type=Path, default=here.parent / "results/locality.csv")
    parser.add_argument("--v1", type=Path, default=here.parent / "results/sweep.csv")
    parser.add_argument("--out", type=Path, default=here.parent / "results/locality-analysis.md")
    args = parser.parse_args()

    local_rows = load(args.locality)
    v1_rows = load(args.v1)
    expected = set()
    for ports, pcts in PCTS.items():
        for pct in pcts:
            config = dict(sweep.BASE, P=ports, BANKS=ports // 2)
            prefix = (pct, config["ARCH"], ports, config["BANKS"], config["L"],
                      config["SETS"], config["BUS"], config["HOP"], config["M"],
                      config["GRAIN"], 1, config["HOLD"], config["GAP"],
                      config["RIDE"], config["ORDERED"])
            for workload in sweep.ALL:
                for seed in range(1, 6):
                    for think in (0, 4):
                        expected.add((*prefix, workload, seed, think))
            if ports == 16:
                for workload in sweep.HOT:
                    for seed in range(1, 6):
                        for think in (1, 2, 8, 16, 64):
                            expected.add((*prefix, workload, seed, think))

    header = ["pct", *sweep.FIELDS]
    if not local_rows or list(local_rows[0]) != header:
        parser.error("Locality CSV header or data is missing")
    keys = [tuple(int(row[name]) for name in header[:18]) for row in local_rows]
    if len(keys) != len(set(keys)):
        parser.error("duplicate Locality configuration/seed/think rows")
    missing, extra = expected - set(keys), set(keys) - expected
    if missing or extra:
        parser.error(f"Locality matrix incomplete: missing={len(missing)} extra={len(extra)}")

    for row in local_rows:
        for name in INT_METRICS:
            if int(row[name]) < 0:
                parser.error(f"negative {name}: {row}")
        if int(row["ops"]) != int(row["ports"]) * 1000:
            parser.error(f"wrong operation count: {row}")
        latency, jain = float(row["mean_latency"]), float(row["jain"])
        if not math.isfinite(latency) or latency <= 0:
            parser.error(f"invalid mean latency: {row}")
        if not math.isfinite(jain) or not 0 < jain <= 1:
            parser.error(f"invalid Jain fairness: {row}")

    v1_index = {tuple(int(row[name]) for name in V1_KEY): row for row in v1_rows}
    comparisons = {}
    comparison_rows = 0
    for ports, pcts in PCTS.items():
        for pct in pcts:
            selected = {
                (int(row["workload"]), int(row["seed"])): row
                for row in local_rows
                if int(row["pct"]) == pct and int(row["ports"]) == ports
                and int(row["think"]) == 4
            }
            ride = {}
            for workload in sweep.ALL:
                for seed in range(1, 6):
                    row = selected[(workload, seed)]
                    key = tuple(int(row[name]) for name in V1_KEY)
                    key = key[:12] + (3,) + key[13:]
                    v1 = v1_index.get(key)
                    if v1 is None:
                        parser.error(f"missing V1 RIDE comparator for P{ports}, PCT={pct}: {key}")
                    if int(row["ops"]) != int(v1["ops"]):
                        parser.error(f"operation count mismatch against V1 at {key}")
                    ride[(workload, seed)] = v1
                    comparison_rows += 1
            comparisons[(ports, pct)] = speedup(selected, ride, sweep.ALL)

    lines = [
        "# Locality-Aware baseline analysis",
        "",
        f"The archived matrix contains {len(local_rows)} rows and exactly covers",
        f"the planned {len(expected)} configuration/seed/think keys. The checker",
        f"validated the full row matrix and {comparison_rows} matched RIDE rows",
        "for the think-4 comparisons. Ratios are cycle speedups for RIDE over",
        "the Locality-Aware reimplementation; values above 1 favor RIDE.",
        "",
        "For each seed, the ratio is the geometric mean across 14 synthetic",
        "workloads. The table reports the mean and two-sided 95% Student-t",
        "interval across the five paired seed-level geometric means (df=4).",
        "",
        "| Cores | PCT | RIDE / Locality cycle ratio (95% CI) |",
        "|---:|---:|---:|",
    ]
    for ports in (2, 4, 8, 16, 32):
        for pct in PCTS[ports]:
            mean, low, high = comparisons[(ports, pct)]
            lines.append(f"| {ports} | {pct} | {mean:.3f} ({low:.3f}–{high:.3f}) |")
    lines += [
        "",
        "## Scope",
        "",
        "This Locality-Aware design is a simplified reimplementation, not the",
        "authors' code. It is a simulation comparison only; it is not formally",
        "proven and does not model a network. The PCT variants are reported",
        "separately at P16 because the measured result depends on that threshold.",
        "The workload set is synthetic, so these ratios are not application",
        "performance claims.",
        "",
        f"Source: `{os.path.relpath(args.locality.resolve(), here.parents[2])}`; "
        f"V1 RIDE comparator: `{os.path.relpath(args.v1.resolve(), here.parents[2])}`.",
        "",
    ]
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text("\n".join(lines))
    print(f"PASS {len(local_rows)} rows; exact matrix; {comparison_rows} V1 RIDE pairs matched")
    print(f"Wrote {args.out}")


if __name__ == "__main__":
    main()
