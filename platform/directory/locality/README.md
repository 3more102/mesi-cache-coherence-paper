# Locality-Aware baseline

A re-implementation of the main idea of Kurian, Khan and Devadas, "The
Locality-Aware Adaptive Cache Coherence Protocol," ISCA 2013
([text](https://dspace.mit.edu/handle/1721.1/86168)), on this repository's
directory. It exists only as a comparison point. It is simulation-tested,
not proven, and it is not the authors' code.

Every core starts with private copies. When a copy is invalidated or a dirty
copy is evicted, the L1 reports how often it was used. Below the threshold
PCT the core loses private caching for that line, and later accesses are
served one word at a time at home. PCT uses at home without another core's
write in between earn a private copy again.

Differences from the paper:

- Full per-core counters, as in its idealized classifier. No limited classifier.
- No timestamp check and no adaptive remote-access threshold.
- Clean evictions are silent here, so they do not demote a core.
- Direct-mapped L1 with a line-sized home array instead of a set-associative
  L2, no network model, and one outstanding miss.

The first two differences ignore hardware cost and favor the baseline or are
neutral under contention. The third removes a benefit the paper reports for
capacity misses, so do not use this baseline to judge capacity behavior.
