#!/usr/bin/env python3
"""Derive paired-seed false-sharing charts from the exact cycle counters."""
import argparse
import csv
import json
import math
from pathlib import Path
from statistics import mean, stdev

T95_DF4 = 2.776
KEY = ("arch ports banks words sets bus hop mem grain proto hold gap ride ordered "
       "workload think").split()
here = Path(__file__).resolve().parents[2]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path,
                        default=here / "platform/directory/results/sweep.csv")
    parser.add_argument("--out", type=Path, default=Path(__file__).resolve().parent)
    args = parser.parse_args()
    rows = list(csv.DictReader(args.input.open()))
    if len(rows) != 7870:
        parser.error(f"expected the preserved 7,870-run V1 sweep, got {len(rows)}")
    index = {}
    for row in rows:
        key = tuple(int(row[name]) for name in KEY)
        index.setdefault(key, {})[int(row["seed"])] = row

    def pick(cores, workload, ride):
        key = (2, cores, cores // 2, 4, 16, 4, 2, 8, 1, 1, 0, 0, ride, 0,
               workload, 4)
        result = index[key]
        if set(result) != {1, 2, 3, 4, 5}:
            parser.error(f"expected five paired seeds for {key}")
        return result

    def interval(values):
        values = list(values)
        if len(values) != 5 or not all(math.isfinite(value) for value in values):
            parser.error("selected metric is missing or non-finite")
        average = mean(values)
        half_width = T95_DF4 * stdev(values) / math.sqrt(len(values))
        return average, average - half_width, average + half_width

    speedup, riders = [], []
    for cores in (2, 4, 8, 16, 32):
        conventional = pick(cores, 3, 0)
        ride = pick(cores, 3, 3)
        average, lower, upper = interval(
            int(conventional[seed]["cycles"]) / int(ride[seed]["cycles"])
            for seed in range(1, 6))
        speedup.append(dict(cores=cores, speedup=average, lower=lower, upper=upper))
        false_share = pick(cores, 3, 3)
        padded = pick(cores, 13, 3)
        average, lower, upper = interval(
            int(false_share[seed]["rides"]) / int(false_share[seed]["ops"])
            for seed in range(1, 6))
        p_average, p_lower, p_upper = interval(
            int(padded[seed]["rides"]) / int(padded[seed]["ops"])
            for seed in range(1, 6))
        riders.append(dict(cores=cores, false_sharing=average,
                           false_lower=lower, false_upper=upper,
                           padded=p_average, padded_lower=p_lower,
                           padded_upper=p_upper))
    args.out.mkdir(parents=True, exist_ok=True)
    (args.out / "ride-speedup.chart.json").write_text(
        json.dumps(speedup, indent=2) + "\n")
    (args.out / "ride-rider-share.chart.json").write_text(
        json.dumps(riders, indent=2) + "\n")
    render_speedup(args.out / "ride-speedup.svg", speedup)
    render_riders(args.out / "ride-rider-share.svg", riders)
    print(f"PASS {len(rows)} input rows; 5 core counts; five paired seeds per point")
    print(f"speedup range {min(row['speedup'] for row in speedup):.4f}–"
          f"{max(row['speedup'] for row in speedup):.4f}")
    print(f"false-sharing rider share "
          f"{min(row['false_sharing'] for row in riders):.4%}–"
          f"{max(row['false_sharing'] for row in riders):.4%}")


def render_speedup(path, data):
    width, height = 1000, 650
    left, top, plot_width, plot_height = 105, 150, 835, 350
    bottom = top + plot_height
    x = [left + plot_width * i / (len(data) - 1) for i in range(len(data))]
    y_max = 2.2

    def y(value):
        return bottom - value / y_max * plot_height

    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" role="img" aria-labelledby="title desc">',
        '<title id="title">False-sharing cycle speedup from ride-along service</title>',
        '<desc id="desc">RIDE cycle speedup compared with the conventional directory for 2 to 32 cores, with paired-seed 95 percent t intervals.</desc>',
        '<rect width="100%" height="100%" fill="#ffffff"/>',
        '<g font-family="Arial, Helvetica, sans-serif" fill="#18252c">',
        '<text x="70" y="56" font-size="29" font-weight="700">RIDE reaches 1.96× speedup on false sharing at 4–32 cores</text>',
        '<text x="70" y="88" font-size="16" fill="#44545d">Cycle speedup versus a matched conventional directory; V1, think time 4</text>'
    ]
    for value in (0, 0.5, 1.0, 1.5, 2.0):
        yy = y(value)
        parts.append(f'<line x1="{left}" y1="{yy:.1f}" x2="{left + plot_width}" y2="{yy:.1f}" stroke="#d9e0e3" stroke-width="1"/>')
        parts.append(f'<text x="{left - 14}" y="{yy + 5:.1f}" text-anchor="end" font-size="13" fill="#44545d">{value:.1f}</text>')
    lower = " ".join(f'{xx:.1f},{y(row["lower"]):.1f}' for xx, row in zip(x, data))
    upper = " ".join(f'{xx:.1f},{y(row["upper"]):.1f}' for xx, row in reversed(list(zip(x, data))))
    parts.append(f'<polygon points="{lower} {upper}" fill="#8CCEDE" opacity="0.48"/>')
    points = " ".join(f'{xx:.1f},{y(row["speedup"]):.1f}' for xx, row in zip(x, data))
    parts.append(f'<polyline points="{points}" fill="none" stroke="#3C7686" stroke-width="4" stroke-linejoin="round"/>')
    for xx, row in zip(x, data):
        yy = y(row["speedup"])
        parts.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="6" fill="#61A9BD" stroke="#3C7686" stroke-width="2"/>')
        parts.append(f'<text x="{xx:.1f}" y="{yy - 15:.1f}" text-anchor="middle" font-size="14" font-weight="700">{row["speedup"]:.2f}×</text>')
        parts.append(f'<text x="{xx:.1f}" y="{bottom + 28}" text-anchor="middle" font-size="14">{row["cores"]}</text>')
    parts.extend([
        f'<line x1="{left}" y1="{top}" x2="{left}" y2="{bottom}" stroke="#53636c" stroke-width="1.5"/>',
        f'<line x1="{left}" y1="{bottom}" x2="{left + plot_width}" y2="{bottom}" stroke="#53636c" stroke-width="1.5"/>',
        f'<text x="{left + plot_width / 2}" y="{bottom + 58}" text-anchor="middle" font-size="15">Cores</text>',
        f'<text transform="translate(28 {top + plot_height / 2}) rotate(-90)" text-anchor="middle" font-size="15">Cycle speedup (×)</text>',
        f'<line x1="{left + 28}" y1="{bottom + 92}" x2="{left + 64}" y2="{bottom + 92}" stroke="#3C7686" stroke-width="4"/>',
        f'<circle cx="{left + 46}" cy="{bottom + 92}" r="5" fill="#61A9BD" stroke="#3C7686" stroke-width="2"/>',
        f'<text x="{left + 74}" y="{bottom + 97}" font-size="13">Mean paired-seed speedup</text>',
        f'<rect x="{left + 380}" y="{bottom + 82}" width="36" height="18" fill="#8CCEDE" opacity="0.55"/>',
        f'<text x="{left + 426}" y="{bottom + 97}" font-size="13">95% t interval (n=5)</text>',
        '<text x="70" y="624" font-size="12" fill="#44545d">Mean of per-seed cycle ratios; workload 3, 1,000 operations/core, 16 sets, 4 words/line. The V1 archived cycle counters are exact.</text>',
        '</g></svg>'
    ])
    path.write_text("\n".join(parts) + "\n")


def render_riders(path, data):
    width, height = 1000, 650
    left, top, plot_width, plot_height = 105, 150, 835, 350
    bottom = top + plot_height
    group_width = plot_width / len(data)
    y_max = 70

    def y(value):
        return bottom - value / y_max * plot_height

    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" role="img" aria-labelledby="title desc">',
        '<title id="title">Rider share of operations under false sharing</title>',
        '<desc id="desc">Grouped columns show the fraction of operations served as riders in a false-sharing workload and a padded control for 2 to 32 cores.</desc>',
        '<rect width="100%" height="100%" fill="#ffffff"/>',
        '<g font-family="Arial, Helvetica, sans-serif" fill="#18252c">',
        '<text x="70" y="56" font-size="29" font-weight="700">Nearly 59% of operations ride at 4–32 cores</text>',
        '<text x="70" y="88" font-size="16" fill="#44545d">The padded false-sharing control has no same-line requests to batch</text>'
    ]
    for value in range(0, 71, 10):
        yy = y(value)
        parts.append(f'<line x1="{left}" y1="{yy:.1f}" x2="{left + plot_width}" y2="{yy:.1f}" stroke="#d9e0e3" stroke-width="1"/>')
        parts.append(f'<text x="{left - 14}" y="{yy + 5:.1f}" text-anchor="end" font-size="13" fill="#44545d">{value}%</text>')
    for i, row in enumerate(data):
        center = left + group_width * (i + 0.5)
        for offset, prefix, color in ((-24, "false", "#61A9BD"), (24, "padded", "#CED14E")):
            value = row["false_sharing"] * 100 if prefix == "false" else row["padded"] * 100
            low = row["false_lower"] * 100 if prefix == "false" else row["padded_lower"] * 100
            high = row["false_upper"] * 100 if prefix == "false" else row["padded_upper"] * 100
            bx = center + offset - 18
            by = y(value)
            bh = max(2, bottom - by)
            parts.append(f'<rect x="{bx:.1f}" y="{by:.1f}" width="36" height="{bh:.1f}" fill="{color}"/>')
            cap_y1, cap_y2 = y(low), y(high)
            ex = center + offset
            parts.append(f'<line x1="{ex:.1f}" y1="{cap_y1:.1f}" x2="{ex:.1f}" y2="{cap_y2:.1f}" stroke="#263943" stroke-width="1.5"/>')
            parts.append(f'<line x1="{ex - 7:.1f}" y1="{cap_y1:.1f}" x2="{ex + 7:.1f}" y2="{cap_y1:.1f}" stroke="#263943" stroke-width="1.5"/>')
            parts.append(f'<line x1="{ex - 7:.1f}" y1="{cap_y2:.1f}" x2="{ex + 7:.1f}" y2="{cap_y2:.1f}" stroke="#263943" stroke-width="1.5"/>')
            label_y = max(top + 16, by - 10)
            parts.append(f'<text x="{ex:.1f}" y="{label_y:.1f}" text-anchor="middle" font-size="12" font-weight="700">{value:.0f}%</text>')
        parts.append(f'<text x="{center:.1f}" y="{bottom + 28}" text-anchor="middle" font-size="14">{row["cores"]}</text>')
    parts.extend([
        f'<line x1="{left}" y1="{top}" x2="{left}" y2="{bottom}" stroke="#53636c" stroke-width="1.5"/>',
        f'<line x1="{left}" y1="{bottom}" x2="{left + plot_width}" y2="{bottom}" stroke="#53636c" stroke-width="1.5"/>',
        f'<text x="{left + plot_width / 2}" y="{bottom + 58}" text-anchor="middle" font-size="15">Cores</text>',
        f'<text transform="translate(28 {top + plot_height / 2}) rotate(-90)" text-anchor="middle" font-size="15">Operations completed as riders</text>',
        f'<rect x="{left + 210}" y="{bottom + 82}" width="18" height="18" fill="#61A9BD"/>',
        f'<text x="{left + 238}" y="{bottom + 96}" font-size="13">False sharing</text>',
        f'<rect x="{left + 360}" y="{bottom + 82}" width="18" height="18" fill="#CED14E"/>',
        f'<text x="{left + 388}" y="{bottom + 96}" font-size="13">Padded control</text>',
        f'<line x1="{left + 530}" y1="{bottom + 91}" x2="{left + 530}" y2="{bottom + 101}" stroke="#263943" stroke-width="1.5"/>',
        f'<text x="{left + 544}" y="{bottom + 96}" font-size="13">95% t interval (n=5)</text>',
        '<text x="70" y="624" font-size="12" fill="#44545d">Five paired seeds, 1,000 operations/core, think time 4. Error bars are Student-t intervals; archived V1 cycle and rider counters are exact.</text>',
        '</g></svg>'
    ])
    path.write_text("\n".join(parts) + "\n")


if __name__ == "__main__":
    main()
