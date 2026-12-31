# Related work and originality check

Titles, authors and venues were confirmed against publisher or author pages on
2026-12-31. Only abstracts and public summaries were consulted for this table,
except where a full text link is given. Read the full papers before citing
specific claims in the manuscript.

| Work | Relation to this repository |
|---|---|
| L. M. Censier and P. Feautrier, "A New Solution to Coherence Problems in Multicache Systems," IEEE Trans. Computers C-27(12), 1978. [doi](https://doi.org/10.1109/TC.1978.1675013) | Origin of the full-map directory used in `platform/directory` |
| A. Gupta, W.-D. Weber and T. Mowry, "Reducing Memory and Traffic Requirements for Scalable Directory-Based Cache Coherence Schemes," ICPP 1990. [text](https://courses.grainger.illinois.edu/CS533/sp2023/reading_list/1c.pdf) | Coarse sharer vectors. The GRAIN parameter is this idea, not a new one |
| B. Fleisch and G. Popek, "Mirage: A Coherent Distributed Shared Memory Design," SOSP 1989. [doi](https://doi.org/10.1145/74850.74871) | Holds a page for a time window before giving it up |
| M. Dubois, J. C. Wang, L. A. Barroso, K. Lee and Y.-S. Chen, "Delayed Consistency and Its Effects on the Miss Rate of Parallel Programs," Supercomputing 1991. [doi](https://doi.org/10.1145/125826.125941) | Delays invalidations to reduce false-sharing misses, under a relaxed model. HOLD keeps strict ownership |
| R. Rajwar, A. Kägi and J. R. Goodman, "Improving the Throughput of Synchronization by Insertion of Delays," HPCA 2000. [author page](https://pages.cs.wisc.edu/~rajwar) | Delayed coherence responses for contended synchronization |
| R. Rajwar, A. Kägi and J. R. Goodman, "Inferential Queueing and Speculative Push for Reducing Critical Communication Latencies," ICS 2003. [doi](https://doi.org/10.1145/782814.782853) | Queues requesters inferred to be contending |
| S. K. Haider, W. Hasenplaugh and D. Alistarh, "Lease/Release: Architectural Support for Scaling Contended Data Structures," PPoPP 2016. [doi](https://doi.org/10.1145/2851141.2851155) | Bounded, software-directed line leases. The closest relative of HOLD |
| H. Zhao, A. Shriraman, S. Kumar and S. Dwarkadas, "Protozoa: Adaptive Granularity Cache Coherence," ISCA 2013. [doi](https://doi.org/10.1145/2485922.2485969) | Variable coherence granularity. The baseline any sector or migration claim must face |
| V. Nagarajan, D. J. Sorin, M. D. Hill and D. A. Wood, *A Primer on Memory Consistency and Cache Coherence*, 2nd ed., 2020. [open access](https://doi.org/10.1007/978-3-031-01764-3) | Terminology for transient states and blocking directories |

## Conclusion

Neither the directory, the coarse map nor the ownership hold is a novel
mechanism. What this artifact can defend today is narrower: an open,
inductively checked RTL directory with a matched snooping control, and a
measured account of when each mechanism loses. A novelty claim needs a
mechanism that differs from the work above and a comparison against
Lease/Release and Protozoa. The search was targeted, not systematic.
