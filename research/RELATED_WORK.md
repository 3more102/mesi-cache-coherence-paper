# Related work and originality check

Titles, authors and venues were confirmed against publisher or author pages on
2026-12-31; the coalescing papers below were checked on 2027-01-02. Full texts
were consulted for the Cluster Cache Monitor journal article, Intra-Cluster
Coalescing, and DL-MSHR. Other entries may still rely on abstracts or public
summaries; read those papers before making specific manuscript claims.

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
| H. Grahn and P. Stenström, "Evaluation of a Competitive-Update Cache Coherence Protocol with Migratory Data Detection," JPDC 1996. [doi](https://doi.org/10.1006/jpdc.1996.0164) | Hybrid update and invalidate policies chosen per block |
| V. Nagarajan, D. J. Sorin, M. D. Hill and D. A. Wood, *A Primer on Memory Consistency and Cache Coherence*, 2nd ed., 2020. [open access](https://doi.org/10.1007/978-3-031-01764-3) | Terminology for transient states and blocking directories |

## Closest work to ride-along service

RIDE has two parts: work is done at home instead of moving the line, and
several requests are served by one trip. Both parts are old.

| Work | What it already does | What differs here |
|---|---|---|
| A. Gottlieb et al., "The NYU Ultracomputer—Designing an MIMD Shared Memory Parallel Computer," IEEE Trans. Computers 1983. [IEEE](http://ieeexplore.ieee.org/document/1676201) | Network switches combine requests for one address | Combining is in the network and for uncached shared memory. RIDE merges at the home of a cached, coherent line |
| G. Pfister and V. Norton, "Hot spot contention and combining in multistage interconnection networks," IEEE Trans. Computers 34(10), 1985. [doi](https://doi.org/10.1109/TC.1985.6312198) | Hot-spot analysis and combining | Same |
| J. Laudon and D. Lenoski, "The SGI Origin: A ccNUMA Highly Scalable Server," ISCA 1997. [text](https://www.cs.umd.edu/class/fall2019/cmsc714/readings/SGI-Origin-2000.pdf) | Software-selected fetch-and-op at memory | Selected by software, atomics only |
| S. Kaxiras and J. R. Goodman, "The GLOW cache coherence protocol extensions for widely shared data," ICS 1996. [doi](https://doi.org/10.1145/237578.237583) | Request combining for widely shared data | RIDE bit 1, readers sharing one transaction, is closest to this |
| Z. Fang et al., "Active Memory Operations," ICS 2007. [text](https://users.cs.utah.edu/~map/papers/ics07.pdf) | Atomics at the home memory controller, with a small coalescer cache that absorbs repeated operations on one word | Special operations written into the program. The coalescer already gives the few-cycles-per-operation behavior of riders |
| G. Kurian, O. Khan and S. Devadas, "The Locality-Aware Adaptive Cache Coherence Protocol," ISCA 2013. [doi](https://doi.org/10.1145/2485922.2485967) | Hardware profiles each line and caches privately only lines with high locality; others are accessed at the shared cache | **Closest for ordinary loads and stores.** Each core is a private or remote sharer of each line, chosen by comparing its past use with a threshold (4 in the paper). Remote sharers read and write single words at home. The directory keeps a mode, a utilization counter and a timestamp per tracked core. RIDE keeps none of these and decides from requests waiting now. [Re-implemented here](../platform/directory/locality/README.md) as a baseline |
| G. Zhang, W. Horn and D. Sanchez, "Exploiting Commutativity to Reduce the Cost of Updates to Shared Data in Cache-Coherent Systems," MICRO 2015. [text](https://people.csail.mit.edu/sanchez/papers/2015.coup.micro.pdf) | Many cores buffer commutative updates at once | New instructions, commutative updates only |
| V. Patel, S. Biswas and M. Chaudhuri, "Leveraging Cache Coherence to Detect and Repair False Sharing On-the-Fly," MICRO 2024. [text](https://www.cse.iitk.ac.in/users/swarnendu/files/papers/micro24.pdf) | Detects false sharing and lets cores keep private copies, with byte-level access metadata | Removes later false-sharing misses entirely, which RIDE does not. It ends privatization on true sharing, which RIDE also serves |
| G. Li, O. Temam, Z. Liu, S. Guo and D. Wang, "Cluster Cache Monitor: Leveraging the Proximity Data in CMP," *International Journal of Parallel Programming* 43(6), 1054–1077, 2015. [doi](https://doi.org/10.1007/s10766-014-0339-0) | The journal version adds a Cluster Request Buffer (CRB): it records redundant same-address L1 misses within a cluster before NoC injection and forwards the returning data to the waiting interfaces | **Closest located miss-coalescing analogue.** RIDE lets requests reach the home bank, then serves eligible reads/stores within the active MESI transaction; it does not use cluster proximity or suppress those initial requests |
| L. Wang, X. Zhao, D. R. Kaeli, Z.-Y. Wang and L. Eeckhout, "Intra-Cluster Coalescing to Reduce GPU NoC Pressure," IPDPS 2018, 990–999. [doi](https://doi.org/10.1109/IPDPS.2018.00108) | A cluster merge table coalesces L1 misses from different SMs before NoC injection and fans returned data out to the waiting SMs | GPU-side request aggregation before the network; RIDE operates at a directory bank after requests arrive |
| Y. Gu and L. Chen, "Dynamically Linked MSHRs for Adaptive Miss Handling in GPUs," ICS 2019, 510–521. [doi](https://doi.org/10.1145/3330345.3330390) | Dynamically reallocates MSHR slot sets between primary-miss entries and secondary-miss capacity | Changes miss-tracking capacity, not the coherence service rule |
| "VAMOs: Versatile Atomic Memory Operations for High-Performance Many-core Architectures," MICRO 2026. [text](https://webs.um.es/aros/papers/pdfs/jferrer-micro26.pdf) | **Closest use of the home queue.** Searches the incoming request queue at home for the same line and sends a contention hint that trains a near/far predictor | Atomics only. The queue does not change how the current request is served; the paper says so. RIDE serves the queued requests in the current transaction |
| B. Ocalan et al., "PhasedStore," HPCA 2026. [text](https://iacoma.cs.uiuc.edu/iacoma-papers/hpca26_2.pdf) | Overlapped write-through stores with directory support and write coalescing | Different goal: ordering under TSO, not contention |

The full Cluster Cache Monitor journal article was checked specifically for
the CRB's queueing point and response fan-out; the Intra-Cluster Coalescing
and DL-MSHR full texts were also consulted. For the Locality-Aware paper,
VAMOs, Active Memory Operations and FSLite the relevant sections were read.
The remaining sources still need full-text review before submission.

## What can be claimed

Defensible, if the final measurements support it:

- A home-side rule that serves the *currently queued* ordinary loads and
  stores for a line inside one ownership transaction, then still hands the
  line to the requester. It needs no predictor, threshold, new instruction
  or directory state. The reviewed CCM CRB is a close but distinct
  pre-NoC coalescer. This targeted search found no identical home-grant rule;
  that is not an absolute novelty claim.
- An inductive proof of coherence for that rule at RTL level, with a bound:
  a request waiting when a store transaction starts completes within it.
- A measurement against a matched directory and a snooper whose hits run in
  parallel, with every losing configuration listed.

Not defensible:

- "First to combine requests," "first to serve contended data at home" or
  "first to use the home queue as a contention signal."
- Better than Lease/Release, FSLite, Protozoa or VAMOs. None was reproduced
  here. Only a bounded hold, similar to a lease, was compared.
- Better than Locality-Aware coherence in general. The re-implementation is
  simplified, and the comparison covers contended synthetic traffic only.
- Any claim about real applications. All workloads are synthetic.

## Other mechanisms

The directory, the coarse map and the ownership hold are not novel. They are
controls and ablations. The search was targeted, not systematic, so a full
review of citing papers is still needed before submission.
