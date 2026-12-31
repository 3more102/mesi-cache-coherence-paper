#!/usr/bin/env python3
"""Write compact deterministic CSV from the 24 verified ledger JSON files."""
import argparse,csv,itertools,json
from pathlib import Path

def summarize(directory,output):
    keys=tuple(itertools.product((2,4),(2,4),(1,3,6),(1,173)))
    columns=("ports","line_words","bus_latency_cycles","seed","cycles","accepted","completed",
             "canceled_accepted","canceled_waiting","live_resets","max_wait_cycles","fairness_bound_cycles",
             "max_intervening_grants","saturated_transactions","saturated_cycles","saturated_accept_interval_cycles",
             "saturated_throughput_numerator","saturated_throughput_denominator","inv_events","invalidated_copies",
             "writeback_pulses","local_hits")
    with output.open("w",newline="") as f:
        writer=csv.writer(f,lineterminator="\n");writer.writerow(columns)
        for p,w,l,s in keys:
            data=json.loads((directory/f"{p}-{w}-{l}-{s}.json").read_text())
            if (data["ports"],data["words"],data["latency_cycles"])!=(p,w,l):
                raise ValueError("ledger identity mismatch")
            t=data["total"];sat=data["analytical_saturation"]
            writer.writerow((p,w,l,s,t["cycles"],t["accepts"],t["completes"],t["canceled_accepted"],
               t["canceled_waiting"],data["live_resets"],data["max_wait_cycles"],data["fairness_bound_cycles"],
               data["max_intervening_grants"],sat["transactions"],sat["cycles"],sat["accept_interval_cycles"],
               *sat["throughput_ratio"],t["invalidation"],t["copies"],t["writeback"],t["local_hit"]))

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("evidence",type=Path)
    parser.add_argument("output",type=Path)
    args=parser.parse_args()
    summarize(args.evidence,args.output)
