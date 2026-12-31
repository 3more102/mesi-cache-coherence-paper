#!/usr/bin/env python3
"""Analyze the new ordered-RIDE and hold-plus-RIDE sweep rows."""
import argparse
import csv
import importlib.util
import math
from pathlib import Path
import statistics
import subprocess
import sys

here = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("sweep", here / "sweep.py")
sweep = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sweep)
T95_DF4 = 2.7764451051977987
WORKLOADS = tuple(sweep.ALL)


def geomean_ci(samples):
    if len(samples) != 5:
        raise ValueError(f"expected five paired seeds, got {len(samples)}")
    mean = statistics.mean(samples)
    half = T95_DF4 * statistics.stdev(samples) / math.sqrt(5)
    return mean, mean - half, mean + half


def paired_geomean(index, ports, think, old, new, field):
    seed_ratios = []
    for seed in range(1, 6):
        ratios = []
        for workload in WORKLOADS:
            old_key = config_key(ports, workload, seed, think, **old)
            new_key = config_key(ports, workload, seed, think, **new)
            ratios.append(float(index[old_key][field]) / float(index[new_key][field]))
        seed_ratios.append(math.exp(statistics.mean(math.log(value) for value in ratios)))
    return geomean_ci(seed_ratios)


def config_key(ports, workload, seed, think, *, ride, ordered, hold, gap):
    c = {**sweep.BASE, "P": ports, "BANKS": ports // 2, "RIDE": ride,
         "ORDERED": ordered, "HOLD": hold, "GAP": gap}
    return (
        c["ARCH"], c["P"], c["BANKS"], c["L"], c["SETS"], c["BUS"],
        c["HOP"], c["M"], c["GRAIN"], 1, c["HOLD"], c["GAP"],
        c["RIDE"], c["ORDERED"], workload, seed, think,
    )


def show(values):
    mean, low, high = values
    return f"{mean:.3f} ({low:.3f}–{high:.3f})"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--csv", type=Path, required=True)
    parser.add_argument("--out", type=Path, default=here / "results/sweep-v1-extended-analysis.md")
    args = parser.parse_args()
    subprocess.run(
        [sys.executable, str(here / "validate_extended_sweep.py"), "--csv", str(args.csv)],
        check=True,
    )
    with args.csv.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    index = {
        tuple(int(row[name]) for name in sweep.KEYS): row
        for row in rows
    }

    ordered = {"ride": 0, "ordered": 1, "hold": 0, "gap": 0}
    ordered_ride = {"ride": 3, "ordered": 1, "hold": 0, "gap": 0}
    ride = {"ride": 3, "ordered": 0, "hold": 0, "gap": 0}
    hold_ride = {"ride": 3, "ordered": 0, "hold": 32, "gap": 2}
    lines = [
        "# Extended V1 riding analysis",
        "",
        "This report uses the validated 9,110-row extended sweep. Each ratio is",
        "computed per seed as the geometric mean across 14 synthetic workloads;",
        "the table reports the mean and two-sided 95% Student-t interval across",
        "five paired seed-level geometric means (df=4). Values above 1 favor the",
        "candidate. These are synthetic throughput/cycle comparisons.",
        "",
        "| Cores | Think | Ordered+RIDE cycles (95% CI) | Ordered+RIDE latency (95% CI) | Hold+RIDE vs RIDE cycles (95% CI) | Hold+RIDE vs RIDE latency (95% CI) |",
        "|---:|---:|---:|---:|---:|---:|",
    ]
    comparisons = 0
    for ports in (2, 4, 8, 16, 32):
        for think in (0, 4):
            values = (
                paired_geomean(index, ports, think, ordered, ordered_ride, "cycles"),
                paired_geomean(index, ports, think, ordered, ordered_ride, "mean_latency"),
                paired_geomean(index, ports, think, ride, hold_ride, "cycles"),
                paired_geomean(index, ports, think, ride, hold_ride, "mean_latency"),
            )
            comparisons += len(WORKLOADS) * 5 * 2
            lines.append(
                f"| {ports} | {think} | {show(values[0])} | {show(values[1])} | "
                f"{show(values[2])} | {show(values[3])} |"
            )
    lines += [
        "",
        f"The paired tables cover {comparisons} configuration/workload/seed/think",
        "comparisons across ordered and held variants. `Ordered+RIDE` compares",
        "`ORDERED=1,RIDE=3` against `ORDERED=1,RIDE=0`. `Hold+RIDE` compares",
        "`HOLD=32,GAP=2,RIDE=3` against `HOLD=0,GAP=0,RIDE=3`; this is a combined",
        "hold-policy comparison, not an isolated estimate of hold's causal effect.",
        "",
        "All workloads are synthetic. The Locality-Aware implementation is",
        "analyzed separately because it is a simplified reimplementation.",
        "",
    ]
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text("\n".join(lines))
    print(f"Wrote {args.out}")


if __name__ == "__main__":
    main()
