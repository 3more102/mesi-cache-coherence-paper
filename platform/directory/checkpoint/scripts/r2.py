p='README.md'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
r("| End-to-end deadlock and starvation freedom | **Argued** below from those lemmas, not machine-checked as one property |",
"| Every accepted request is answered within an explicit cycle bound, which excludes deadlock, livelock and starvation | **Inductively proven** for the `bound` configurations, up to 8 cores so far. Larger sizes are argued from the component lemmas |")
i=s.index("Progress argument: a waiting"); j=s.index("## Ride-along service")
s=s[:i]+"""The progress proof (`formal/progress.svh`) gives each waiting core a
countdown: an upper bound on the cycles until its answer. The countdown must
fall every cycle, whatever the other cores do. With H = HOP, P = PORTS,
B = BANKS, M = MEM_CYCLES, R = P − 1 when riding is built in and 0 otherwise,
and X = HOLD + 2 when holding is built in and 0 otherwise:

- one transaction takes at most T = 4H + (5 + X)B + M + R cycles;
- one request takes at most Q = T + P(T + 1) cycles from its arrival at home;
- a miss with a dirty eviction takes at most 2(H − 1 + Q) + 1 cycles.

The bound is safe, not tight. An idle L1 also accepts an offered request
within two cycles.

Extending this proof exposed a hole in the earlier matrix. SETS was always a
multiple of BANKS, so a victim and the line replacing it shared a home bank.
The cross-bank case is now covered. One auxiliary assertion was too strong
there and was corrected. The RTL did not change.

"""+s[j:]
s=s.replace("`formal/outcomes.txt` (partial). The sweep","`formal/outcomes.txt` (69 jobs, before the cross-bank and response-bound\n> proofs were added). The sweep")
s=s.replace("`verify.txt` and `mutants.txt` (complete) and\n> `formal","`verify.txt`, `mutants.txt` and\n> `formal")
open(p,'w').write(s)
