"""Render the four-port, three-cycle paced-write result as a paper figure."""
import argparse
import csv
from pathlib import Path

import matplotlib.pyplot as plt

HERE = Path(__file__).resolve().parent


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("output", type=Path, help="output path (.svg, .png or .pdf)")
    args = cli.parse_args()
    with (HERE / "paced_writes.csv").open(encoding="utf-8") as stream:
        rows = [r for r in csv.DictReader(stream) if r["ports"] == "4" and r["bus_cycles"] == "3"]
    gaps = [0, 1, 2, 4, 8]
    plt.rcParams.update({"svg.fonttype": "none", "svg.hashsalt": "mesi-pacing-v1",
                         "font.family": "DejaVu Sans", "font.size": 10})
    fig, (left, right) = plt.subplots(1, 2, figsize=(8.7, 3.25), layout="constrained")
    for name, color, marker in (("same-line", "#A02E33", "o"), ("separate-lines", "#16677B", "s")):
        data = {int(r["gap"]): r for r in rows if r["layout"] == name}
        for ax, key in ((left, "window_cycles"), (right, "p95_release_to_response")):
            ax.plot(gaps, [int(data[g][key]) for g in gaps],
                    marker=marker, color=color, label=name.replace("-", " "))
    left.set(title="(a) Completion window", ylabel="Cycles from first release (inclusive)")
    right.set(title="(b) Request delay (95th percentile)", ylabel="Cycles from release to response")
    for ax in (left, right):
        ax.set(xticks=gaps, xticklabels=["0\n(burst)", "1", "2", "4", "8"],
               xlabel="Scheduled release gap (cycles)", ylim=(0, None))
        ax.grid(axis="y", alpha=.25)
    left.legend(frameon=False, loc="upper left")
    fig.suptitle("Paced writes: four interfaces, three-cycle bus service", fontsize=12, fontweight="bold")
    metadata = {"Date": None} if args.output.suffix == ".svg" else {}
    fig.savefig(args.output, dpi=180, metadata=metadata)
    plt.close(fig)


if __name__ == "__main__":
    main()
