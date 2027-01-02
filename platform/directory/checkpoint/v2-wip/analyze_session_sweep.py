#!/usr/bin/env python3
"""Summarize the validated five-seed V2 session matrix."""
import argparse
import csv
import math
from pathlib import Path
import statistics
import subprocess
import sys

here = Path(__file__).resolve().parent
T95_DF4 = 2.7764451051977987
MODES = ((0, 0), (32, 4), (128, 24))
METRICS = (
    "ops", "cycles", "mean_latency", "p50", "p99", "max_latency", "jain",
    "hits", "transactions", "remote_lookups", "useful", "dirty",
    "writebacks", "busy_cycles", "rides", "bytes",
)


def mean_ci(values):
    values = [float(value) for value in values]
    if len(values) != 5:
        raise ValueError(f"expected five paired seeds, got {len(values)}")
    mean = statistics.mean(values)
    half_width = T95_DF4 * statistics.stdev(values) / math.sqrt(5)
    return mean, mean - half_width, mean + half_width


def fmt_ci(values, digits=1):
    mean, low, high = mean_ci(values)
    return f"{mean:.{digits}f} ({low:.{digits}f}–{high:.{digits}f})"


def fmt_ratio(values):
    return fmt_ci(values, 3)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--csv", type=Path, default=here / "results/session-sweep-v2-wip.csv")
    parser.add_argument("--out", type=Path, default=here / "results/session-sweep-v2-wip.md")
    args = parser.parse_args()

    subprocess.run(
        [sys.executable, str(here / "validate_session_sweep.py"), str(args.csv)],
        check=True,
    )
    with args.csv.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    index = {
        (int(row["ports"]), int(row["session"]), int(row["linger"]),
         int(row["ram"]), int(row["workload"]), int(row["seed"])): row
        for row in rows
    }

    for ports in (2, 4, 8, 16, 32):
        for seed in range(1, 6):
            baseline = index[(ports, 0, 0, 0, 13, seed)]
            for session, linger in MODES[1:]:
                candidate = index[(ports, session, linger, 0, 13, seed)]
                if any(baseline[name] != candidate[name] for name in METRICS):
                    raise ValueError(
                        f"padded control changed at P{ports}, seed {seed}, "
                        f"SESSION={session}/LINGER={linger}"
                    )

    lines = [
        "# V2 session matrix (WIP)",
        "",
        "This report is generated from the 300-row, five-seed matrix. The",
        "validator checks exact matrix coverage, 150 register/RAM pairs, and",
        "50 session-off rows matching all 14 V1 integer metrics. Workload 3 is",
        "false sharing; workload 13 is its padded control. The control is",
        "identical across all session settings for every reported metric.",
        "",
        "Each row below uses `RAM=0`; exact `RAM=0`/`RAM=1` parity is checked",
        "for all output fields. Intervals are two-sided 95% Student-t intervals",
        "over five seeds (df=4). Speedup ratios pair by seed and favor the",
        "session setting when greater than 1. Jain fairness is a mean with the",
        "observed seed range, not a confidence interval.",
        "",
        "| Cores | SESSION/LINGER | Mean cycles (95% CI) | Cycle ratio (95% CI) | Mean latency (95% CI) | Latency ratio (95% CI) | Rider share | Jain mean (observed range) |",
        "|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]

    for ports in (2, 4, 8, 16, 32):
        baseline = sorted(
            (index[(ports, 0, 0, 0, 3, seed)] for seed in range(1, 6)),
            key=lambda row: int(row["seed"]),
        )
        for session, linger in MODES:
            group = sorted(
                (index[(ports, session, linger, 0, 3, seed)] for seed in range(1, 6)),
                key=lambda row: int(row["seed"]),
            )
            cycles = fmt_ci([row["cycles"] for row in group])
            latencies = fmt_ci([row["mean_latency"] for row in group], 3)
            if session == 0:
                cycle_ratio = latency_ratio = "1.000 (1.000–1.000)"
            else:
                cycle_ratio = fmt_ratio([
                    int(base["cycles"]) / int(row["cycles"])
                    for base, row in zip(baseline, group)
                ])
                latency_ratio = fmt_ratio([
                    float(base["mean_latency"]) / float(row["mean_latency"])
                    for base, row in zip(baseline, group)
                ])
            rider = statistics.mean(
                int(row["rides"]) / int(row["ops"]) * 100 for row in group
            )
            fairness = [float(row["jain"]) for row in group]
            lines.append(
                f"| {ports} | {session}/{linger} | {cycles} | {cycle_ratio} | "
                f"{latencies} | {latency_ratio} | {rider:.2f}% | "
                f"{statistics.mean(fairness):.6f} "
                f"({min(fairness):.6f}–{max(fairness):.6f}) |"
            )

    lines += [
        "",
        "## Interpretation and limits",
        "",
        "`SESSION=32/LINGER=4` regresses at P2 but gives a modest cycle gain",
        "from P4 onward. `SESSION=128/LINGER=24` improves this false-sharing",
        "case at every tested core count: 1.172× at P2 and 1.424×–1.427× at",
        "P4–P32. Mean issue-to-response latency improves by 1.363× at P2 and",
        "1.861×–1.867× at P4–P32. Observed rider share is about 99% for both",
        "session settings; observed Jain fairness remains at least 0.9964.",
        "",
        "These are synthetic targeted workloads, not application results. Only",
        "one line-session parameterization per session length is tested, so the",
        "matrix does not isolate `SESSION` from `LINGER`. The session-enabled",
        "progress proof currently passes only at P2; the P4 attempts time out.",
        "Do not treat this WIP result as a broad V2 performance claim.",
        "",
    ]
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text("\n".join(lines))
    print(f"Wrote {args.out}")


if __name__ == "__main__":
    main()
