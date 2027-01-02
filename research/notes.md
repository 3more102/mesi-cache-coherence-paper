# Research Notes: RIDE Related-Work Review

**Status:** cross-checking
**Depth:** Quick

## Plan

- **Question:** Does prior architecture work already serve currently queued ordinary same-line requests from the home within one ownership transaction, and which novelty claims remain defensible?
- **Scope:** Full-text primary work on home-queue use, request combining, and false-sharing/locality policies. Exclude unrelated coherence surveys and unsupported priority claims.
- **Audience:** Computer-architecture reviewers.
- **Deliverable:** A cited synthesis in research/related-work-review.md, followed by evidence-based edits to RELATED_WORK.md and the manuscript.

## Focus Areas

| # | Area | Status | Sources |
|---|---|---|---|
| 1 | Home-queue use and atomic coalescing | blocked: full-text access | 0 verified full texts |
| 2 | Request combining in coherent caches and networks | blocked: search access | 0 verified full texts |
| 3 | False-sharing and locality policies | blocked: search access | 0 verified full texts |

## Coverage Checklist

- [ ] Does any reviewed work serve ordinary queued requests for a cached line inside one ownership transaction? Moved to Gaps: no full text was available.
- [ ] What does VAMOs inspect in the home request queue, and what effect does its hint have on the current request? Moved to Gaps: the direct PDF fetch returned HTTP 402.
- [ ] How do GLOW, Active Memory Operations, and network combiners differ in operation type and combining point? Moved to Gaps: no full-text evidence was available.
- [ ] How do Locality-Aware, FSLite, Protozoa, Lease/Release, and delayed-consistency approaches differ in state, ownership, and false-sharing behavior? Moved to Gaps: no full-text evidence was available.
- [ ] Which novelty statements are directly supported, and which broader priority or performance claims must be removed? Moved to Gaps: no new claim was accepted.
- [ ] Which primary full texts were accessible, and what access gaps limit the conclusion? Moved to Gaps: all attempted search/fetch routes were blocked.

## Findings Log

_[@key] markers reference sources in research/sources.json._

### Home-queue use and atomic coalescing

- No new full-text claim accepted. A direct fetch of the VAMOs PDF returned HTTP 402; no source snapshot was saved.

### Request combining in coherent caches and networks

- The delegated search attempts returned HTTP 402 before source selection; no full-text evidence was saved.

### False-sharing and locality policies

- The delegated search attempts returned HTTP 402 before source selection; no full-text evidence was saved.

### Additional full-text retrieval attempts (2027-01-01)

- `webFetch` attempts for the [Active Memory Operations](https://users.cs.utah.edu/~map/papers/ics07.pdf), [FSLite](https://www.cse.iitk.ac.in/users/swarnendu/files/papers/micro24.pdf), and [PhasedStore](https://iacoma.cs.uiuc.edu/iacoma-papers/hpca26_2.pdf) PDFs returned HTTP 402 Payment Required. No text was obtained and no related-work claim was changed.

## Conflicts & Open Questions

- An abstract/metadata-only lead reported by a delegated search is not evidence for this review and remains unverified.
- The existing RELATED_WORK.md contains earlier targeted summaries, but this pass did not re-verify those claims against complete papers.

## Gaps

- The full-text review is blocked because webSearch and webFetch returned HTTP 402; browser-based PDF inspection could not be started here.
- No research/sources.json registry or full-text snapshots were created, and no novelty claim was broadened.
- User input needed: attach the closest papers as PDFs or provide accessible full-text URLs; otherwise resume when search/fetch access is restored.
