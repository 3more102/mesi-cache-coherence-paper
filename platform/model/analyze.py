"""Independent checks and paired estimates by stochastic seed (stdlib only)."""
import csv
import sys
from collections import defaultdict
from statistics import mean, stdev

with open(sys.argv[1], newline="") as f:
    rows = list(csv.DictReader(f))
assert len({tuple(list(r.values())[:14]) for r in rows}) == len(rows)
groups = defaultdict(dict)
random_n = 0
all_n = 0
for r in rows:
    n, cycles, hits, busy, phases, mem, peer, ownership, upgrades, local = (
        int(r[k]) for k in "requests cycles hits busy phases memreads c2c ownership upgrades local".split())
    all_n += n
    assert n + busy <= cycles and phases * int(r["bus"]) <= busy
    assert local + upgrades == hits and hits + mem + peer == n
    assert int(r["transfers"]) <= ownership <= n - local
    assert int(r["p50"]) <= int(r["p95"]) <= int(r["p99"])
    assert 0 < float(r["jain"]) <= 1
    assert abs(float(r["mean_latency"]) - (busy+n+int(r["total_wait"]))/n) < 1e-7
    if r["workload"] in ("true", "private", "producer"):
        assert int(r["splits"]) == 0
    if r["words"] == "8":
        key = (r["workload"], r["ports"], r["protocol"], r["seed"])
        groups[key][r["policy"]] = r
        if key[0] == "random" and key[2] == "MESI" and r["policy"] == "line":
            random_n += n
assert len(rows) >= 500 and random_n >= 1_000_000
pairs = defaultdict(list)
for (name, ports, proto, seed), policies in sorted(groups.items()):
    line, adaptive, word = (policies[k] for k in ("line", "adaptive", "word"))
    if name == "false":
        assert int(line["ownership"]) == 512 and int(word["ownership"]) == int(ports)
        assert int(adaptive["ownership"]) == 4 + int(ports)
        assert int(adaptive["cycles"]) == 512 + (5 + int(ports))*3
    if name in ("true", "paced", "private", "producer"):
        assert list(line.values())[14:] == list(adaptive.values())[14:]
    if name == "evict":
        assert int(adaptive["cycles"]) > int(line["cycles"])
    base = int(line["cycles"])
    for alt in (adaptive, word):
        own = int(line["ownership"])
        pairs[(name, ports, proto, alt["policy"])].append((
            base, int(alt["cycles"]), 100*(1-int(alt["cycles"])/base),
            100*(1-int(alt["ownership"])/own) if own else None))
out = csv.writer(sys.stdout, lineterminator="\n")
out.writerow(["workload", "ports", "protocol", "policy", "seeds", "line_mean_cycles",
              "mean_cycles", "mean_cycle_reduction_pct", "sd_cycle_reduction_pp",
              "min_cycle_reduction_pct", "max_cycle_reduction_pct", "mean_ownership_reduction_pct"])
for key, v in sorted(pairs.items()):
    base, alt, reductions, ownership = zip(*v)
    stats = [mean(base), mean(alt), mean(reductions), stdev(reductions) if len(v)>1 else None,
             min(reductions), max(reductions), mean(ownership) if None not in ownership else None]
    out.writerow([*key, len(v), *("" if x is None else f"{x:.6f}" for x in stats)])
print(f"PASS {len(rows)} runs, {all_n} transactions, {random_n} random before policy/protocol replay", file=sys.stderr)
