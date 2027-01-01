#!/usr/bin/env python3
"""Independent accounting of actual native clock-edge traces."""
from __future__ import annotations
import argparse
import csv
import json
from collections import Counter,defaultdict
from pathlib import Path

FIELDS=("cycle","phase","reset","req","wr","addr","data","ready","prebusy",
        "valid","response","postbusy","ownership","invalidation","writeback","local_hit","copies")
HEX_FIELDS={"req","wr","addr","data","ready","valid","response"}
BOOL_FIELDS={"reset","prebusy","postbusy","ownership","invalidation","writeback","local_hit"}

class LedgerError(ValueError):
    pass

def check(test,cycle,message):
    if not test:
        raise LedgerError(f"cycle {cycle}: {message}")

def parse_rows(f,ports):
    reader=csv.DictReader(f)
    if tuple(reader.fieldnames or ())!=FIELDS:
        raise LedgerError("invalid trace header")
    limits={"req":ports,"wr":ports,"ready":ports,"valid":ports,
            "addr":6*ports,"data":32*ports,"response":32*ports}
    for row in reader:
        if set(row)!=set(FIELDS) or any(row[k] is None for k in FIELDS):
            raise LedgerError("incomplete trace row")
        try:
            r={k:int(row[k],16 if k in HEX_FIELDS else 10) for k in FIELDS}
        except (TypeError,ValueError) as exc:
            raise LedgerError("non-numeric or unknown trace field") from exc
        c=r["cycle"]
        for k in BOOL_FIELDS:check(r[k] in (0,1),c,f"invalid flag {k}")
        for k,bits in limits.items():check(0<=r[k]<(1<<bits),c,f"out-of-range {k}")
        check(0<=r["copies"]<=ports-1,c,"copy count outside bounds")
        yield r

def analyze(f,*,ports,words,latency,bursts,random_cycles):
    if ports not in (2,4,8) or words not in (2,4) or latency not in (1,3,6):
        raise LedgerError("unsupported capture configuration")
    if type(bursts) is not int or bursts<1 or type(random_cycles) is not int or random_cycles<1:
        raise LedgerError("invalid capture workload bounds")
    waiting={};pending=None;turn=0
    last_cycle=1;last_phase=0;last_reset=False
    latest=[0]*64;metrics=defaultdict(Counter)
    port_metrics=[Counter() for _ in range(ports)]
    per_port_waits=[Counter() for _ in range(ports)]
    per_port_service=[Counter() for _ in range(ports)]
    saturated=[];warm=[];readback=set();reset_cancelled=0;reset_wait_cancelled=0;live_resets=0
    max_intervening=0
    fairness_bound=ports*(2*latency+1)-1

    for row in parse_rows(f,ports):
        c=row["cycle"];phase=row["phase"];st=metrics[phase]
        check(c==last_cycle+1,c,"non-contiguous cycle")
        check(last_phase<=phase<=4,c,"phase ordering")
        last_cycle,last_phase=c,phase
        st["cycles"]+=1
        check(row["prebusy"]==int(pending is not None),c,"pre-edge busy disagrees with accepted ledger")
        if row["reset"]:
            check(not row["req"] and not row["ready"] and not row["valid"] and not row["postbusy"],c,"reset traffic or busy response")
            check(not any(row[k] for k in ("ownership","invalidation","writeback","local_hit","copies")),c,"event during reset")
            st["reset_cycles"]+=1
            if not last_reset:
                st["reset_episodes"]+=1
                if phase==2 and pending is not None and waiting:
                    live_resets+=1
            if pending is not None:
                st["canceled_accepted"]+=1
                port_metrics[pending["port"]]["canceled"]+=1
                reset_cancelled+=1
                st["canceled_after_eviction"]+=pending["eviction"]
            st["canceled_waiting"]+=len(waiting);reset_wait_cancelled+=len(waiting)
            for p,offer in waiting.items():
                port_metrics[p]["canceled_waiting"]+=1
                port_metrics[p]["canceled_wait_cycles"]+=c-offer["start"]
                st["canceled_wait_cycles"]+=c-offer["start"]
            waiting.clear();pending=None;turn=0;latest=[0]*64
            last_reset=True
            continue
        last_reset=False
        req=row["req"]
        if req.bit_count()>1:st["simultaneous_offer_cycles"]+=1
        for p in range(ports):
            offered=bool(req&(1<<p))
            item=((row["wr"]>>p)&1,(row["addr"]>>(6*p))&63,(row["data"]>>(32*p))&0xffffffff)
            if p in waiting:
                check(offered and item==waiting[p]["item"],c,f"unstable waiting offer port {p}")
            elif offered:
                check(pending is None or pending["port"]!=p,c,f"second outstanding request port {p}")
                waiting[p]={"start":c,"item":item,"intervening":0}
                port_metrics[p]["offers"]+=1
        choose=None
        if pending is None:
            choose=next(((turn+i)%ports for i in range(ports) if req&(1<<((turn+i)%ports))),None)
        expected_ready=0 if choose is None else 1<<choose
        check(row["ready"]==expected_ready,c,"round-robin grant or ready mismatch")
        if choose is not None:
            record=waiting.pop(choose)
            wait=c-record["start"]
            check(wait<=fairness_bound,c,"accepted wait exceeds analytic bound")
            check(record["intervening"]<=ports-1,c,"too many intervening grants")
            max_intervening=max(max_intervening,record["intervening"])
            for w in waiting.values():
                w["intervening"]+=1
            wr,a,value=record["item"]
            pending={"port":choose,"cycle":c,"phase":phase,"write":wr,"addr":a,"data":value,
                     "wait":wait,"eviction":0}
            turn=(choose+1)%ports
            st["accepts"]+=1;st["wait_cycles"]+=wait
            port_metrics[choose]["accepts"]+=1;port_metrics[choose]["wait_cycles"]+=wait
            per_port_waits[choose][wait]+=1
            st["grant_cycles"]+=1
        elif pending is not None:st["pending_cycles"]+=1
        else:st["idle_cycles"]+=1
        for p,r in waiting.items():
            check(c-r["start"]<=fairness_bound,c,f"waiting port {p} exceeds bound")
            check(r["intervening"]<=ports-1,c,f"waiting port {p} exceeds round-robin grant bound")
        val=row["valid"]
        check(val.bit_count()<=1,c,"multiple response ports")
        if pending is None:
            check(not val and not any(row[k] for k in ("ownership","invalidation","writeback","local_hit","copies")),c,"orphan response or event")
        else:
            p=pending["port"];elapsed=c-pending["cycle"]
            check(elapsed<=2*latency,c,"transaction service watchdog exceeded")
            check(val in (0,1<<p),c,"response delivered to wrong port")
            if val:
                check(elapsed in (0,latency,2*latency),c,"unexpected service interval")
                check(bool(pending["eviction"])==(elapsed==2*latency),c,"dirty-eviction interval accounting mismatch")
                check(row["local_hit"]==int(elapsed==0),c,"local-hit accounting mismatch")
                check(row["ownership"]==int(elapsed>0 and pending["write"]),c,"ownership accounting mismatch")
                check(row["invalidation"]==int(row["copies"]>0),c,"copy/event conservation mismatch")
                check(not row["copies"] or (elapsed>0 and pending["write"]),c,"invalidation without bus write")
                check(not row["writeback"] or (elapsed>0 and not pending["write"]),c,"unexpected final writeback")
                if pending["write"]:latest[pending["addr"]]=pending["data"]
                expected=latest[pending["addr"]]
                check((row["response"]>>(32*p))&0xffffffff==expected,c,"architectural response data mismatch")
                st["completes"]+=1;st["service_cycles"]+=elapsed
                port_metrics[p]["completes"]+=1;port_metrics[p]["service_cycles"]+=elapsed
                per_port_service[p][elapsed]+=1
                st["dirty_evictions"]+=pending["eviction"]
                st["dirty_reads"]+=row["writeback"]
                if pending["phase"]==0:
                    warm.append((p,pending["write"],pending["addr"],elapsed))
                if pending["phase"]==1:
                    check(phase==1,c,"saturated transaction crosses phase")
                    saturated.append((p,pending["cycle"],c,pending["wait"],elapsed,pending["eviction"],
                                      pending["write"],pending["addr"],row["ownership"],row["copies"],row["local_hit"]))
                if pending["phase"]==4:
                    check(not pending["write"],c,"write during readback")
                    key=(p,pending["addr"])
                    check(key not in readback,c,"duplicate readback")
                    readback.add(key)
                pending=None
            else:
                check(not any(row[k] for k in ("ownership","invalidation","local_hit","copies")),c,"response event without completion")
                if row["writeback"]:
                    check(elapsed==latency and not pending["eviction"],c,"unexpected intermediate writeback")
                    pending["eviction"]=1
                    st["intermediate_writebacks"]+=1
                check(elapsed<2*latency,c,"response missing at maximum interval")
        check(row["postbusy"]==int(pending is not None),c,"post-edge busy disagrees with accepted ledger")
        for key in ("ownership","invalidation","copies","writeback","local_hit","postbusy"):
            st[key]+=row[key]
    check(last_phase==4 and pending is None and not waiting,last_cycle,"incomplete final drain")
    check({0,1,2,4}<=set(metrics)<=set(range(5)),last_cycle,"missing workload phase")
    check(metrics[2]["cycles"]==random_cycles,last_cycle,"random duration mismatch")
    check(live_resets>=2 and reset_cancelled>=live_resets and reset_wait_cancelled>=live_resets,last_cycle,"insufficient live reset cancellation")
    check(readback=={(p,a) for p in range(ports) for a in range(64)},last_cycle,"incomplete full readback")
    check(warm==[(p,1,p*words,latency) for p in range(ports)],last_cycle,"warm-up transaction mismatch")
    # Exact analytical saturated sequence: every port alternates two dirty
    # tags in its own set; one dirty eviction + one refill, no sharing.
    interval=2*latency+1;n=ports*bursts
    check(len(saturated)==n,last_cycle,"saturation count mismatch")
    first=saturated[0][1]
    saturated_waits=[0]*ports
    for i,(p,ac,done,wait,service,eviction,wr,a,own,copies,hit) in enumerate(saturated):
        round_no=i//ports
        check(p==i%ports and ac==first+i*interval,last_cycle,"analytic saturation round-robin interval mismatch")
        expected_wait=p*interval if round_no==0 else (ports-1)*interval
        expected_addr=(p+max(4,ports)*((round_no+1)%2))*words
        check((wait,service,eviction,wr,a,own,copies,hit)==(expected_wait,2*latency,1,1,expected_addr,1,0,0),
              last_cycle,"analytic saturated transaction mismatch")
        check(done==ac+2*latency,last_cycle,"analytic completion mismatch")
        saturated_waits[p]+=wait
    check(metrics[1]["cycles"]==n*interval,last_cycle,"saturated cycle conservation mismatch")
    for phase,m in metrics.items():
        check(m["cycles"]==m["reset_cycles"]+m["grant_cycles"]+m["pending_cycles"]+m["idle_cycles"],
              last_cycle,f"cycle partition mismatch phase {phase}")
    total=Counter()
    for m in metrics.values():total.update(m)
    check(total["accepts"]==total["completes"]+total["canceled_accepted"],last_cycle,"accepted transaction conservation mismatch")
    check(sum(m["offers"] for m in port_metrics)==total["accepts"]+total["canceled_waiting"],last_cycle,"offered transaction conservation mismatch")
    check(total["intermediate_writebacks"]==total["dirty_evictions"]+total["canceled_after_eviction"],
          last_cycle,"intermediate writeback conservation mismatch")
    check(total["writeback"]==total["intermediate_writebacks"]+total["dirty_reads"],
          last_cycle,"writeback pulse conservation mismatch")
    for p,m in enumerate(port_metrics):
        check(m["offers"]==m["accepts"]+m["canceled_waiting"],last_cycle,f"port {p} offered conservation mismatch")
        check(m["accepts"]==m["completes"]+m["canceled"],last_cycle,f"port {p} accepted conservation mismatch")
    return {"ports":ports,"words":words,"latency_cycles":latency,"bursts_per_port":bursts,
            "random_cycles":random_cycles,"total":dict(total),
            "analytical_saturation":{"transactions":n,"cycles":n*interval,
                "accept_interval_cycles":interval,"throughput_ratio":[1,interval],
                "per_port_wait_cycles":saturated_waits},
            "max_wait_cycles":max(max(h,default=0) for h in per_port_waits),
            "fairness_bound_cycles":fairness_bound,"max_intervening_grants":max_intervening,
            "live_resets":live_resets,
            "ports_ledger":[{**dict(m),"wait_histogram":dict(sorted(w.items())),
                             "service_histogram":dict(sorted(s.items()))}
                             for m,w,s in zip(port_metrics,per_port_waits,per_port_service)],
            "phases":{str(k):dict(v) for k,v in sorted(metrics.items())}}

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace",type=Path)
    for name in ("ports","words","latency","bursts","random_cycles"):
        parser.add_argument("--"+name.replace("_","-"),type=int,required=True)
    parser.add_argument("--json",type=Path)
    args=parser.parse_args()
    try:
        with args.trace.open() as f:
            result=analyze(f,ports=args.ports,words=args.words,latency=args.latency,
                           bursts=args.bursts,random_cycles=args.random_cycles)
    except (OSError,LedgerError) as exc:
        parser.error(str(exc))
    if args.json:
        args.json.write_text(json.dumps(result,sort_keys=True,indent=2)+"\n")
    t=result["total"];sat=result["analytical_saturation"]
    print(f"PASS ports={args.ports} words={args.words} latency={args.latency} cycles={t['cycles']} "
          f"accepts={t['accepts']} completes={t['completes']} canceled={t['canceled_accepted']} "
          f"canceled_offers={t['canceled_waiting']} live_resets={result['live_resets']} "
          f"max_wait={result['max_wait_cycles']} bound={result['fairness_bound_cycles']} "
          f"max_intervening={result['max_intervening_grants']} saturated_cycles={sat['cycles']} "
          f"saturated_transactions={sat['transactions']} interval={sat['accept_interval_cycles']} "
          f"inv_events={t['invalidation']} inv_copies={t['copies']} writeback={t['writeback']} hits={t['local_hit']}")

if __name__=="__main__":main()
