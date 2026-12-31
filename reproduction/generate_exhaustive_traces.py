#!/usr/bin/env python3
"""Enumerate complete reachable transaction abstraction; emit native replay vectors."""
from __future__ import annotations
import argparse
from collections import Counter,deque
from dataclasses import dataclass
from pathlib import Path

I,S,E,M=0,1,2,3
PORTS=2
SETS=4

@dataclass(frozen=True)
class State:
    resident: tuple[tuple[int,int]|None,...]
    memory: tuple[int,...]
    latest: tuple[int,...]
    turn: int

@dataclass(frozen=True)
class Action:
    port: int
    write: int
    addr: int
    value: int

@dataclass(frozen=True)
class Transition:
    response: int
    intervals: int
    ownership: int
    copies: int
    eviction: int
    dirty_read: int
    local_hit: int

def initial():
    return State((None,)*(PORTS*SETS),(0,)*64,(0,)*64,0)

def validate(s,words):
    for line in range(64//words):
        holders=[v[1] for v in s.resident if v is not None and v[0]==line]
        if any(v not in (S,E,M) for v in holders):
            raise RuntimeError("invalid reference holder")
        if (E in holders or M in holders) and len(holders)!=1:
            raise RuntimeError("reference ownership invariant")
        start=line*words
        if M not in holders and s.memory[start:start+words]!=s.latest[start:start+words]:
            raise RuntimeError("reference clean memory invariant")
    for i,v in enumerate(s.resident):
        if v is not None and v[0]%SETS!=i%SETS:
            raise RuntimeError("reference direct-map invariant")

def action(port,write,addr):
    return Action(port,write,addr,(0xA5000000|(port<<8)|addr) if write else 0)

def transition(s,a,words):
    # Integer line directory and architectural word model, independent of RTL.
    line=a.addr//words;slot=line%SETS;index=a.port*SETS+slot
    cells=list(s.resident);memory=list(s.memory);latest=list(s.latest)
    prior=cells[index];hit=prior is not None and prior[0]==line
    local=hit and (not a.write or prior[1]!=S)
    evict=dirty_read=copies=0
    if not local:
        if prior is not None and prior[0]!=line and prior[1]==M:
            start=prior[0]*words
            memory[start:start+words]=latest[start:start+words]
            evict=1
        peer=(1-a.port)*SETS+slot
        old=cells[peer]
        has=old is not None and old[0]==line
        if has:
            if not a.write and old[1]==M:
                start=line*words
                memory[start:start+words]=latest[start:start+words]
                dirty_read=1
            cells[peer]=None if a.write else (line,S)
        if a.write:copies=int(has)
        cells[index]=(line,M if a.write else S if has else E)
    elif a.write:
        cells[index]=(line,M)
    if a.write:latest[a.addr]=a.value
    next_state=State(tuple(cells),tuple(memory),tuple(latest),1-a.port)
    info=Transition(latest[a.addr],0 if local else 1+evict,
                    int(bool(a.write and not local)),copies,evict,dirty_read,int(local))
    return next_state,info

def explore(words):
    alphabet=tuple(action(p,w,a) for p in range(PORTS) for w in (0,1)
                   for a in (0,1,4*words))
    start=initial()
    representatives={start:()}
    q=deque([start])
    depths=Counter({0:1})
    while q:
        state=q.popleft()
        prefix=representatives[state]
        validate(state,words)
        for a in alphabet:
            nxt,_=transition(state,a,words)
            validate(nxt,words)
            if nxt not in representatives:
                if len(representatives)>=10000:
                    raise RuntimeError("reference state cap exceeded")
                representatives[nxt]=prefix+(a,)
                depths[len(prefix)+1]+=1
                q.append(nxt)
    return alphabet,representatives,depths

def write_decimal(f,*values):
    f.write(" ".join(str(v) for v in values)+"\n")

def write_trace(f,prefix,suffix,words,kind):
    # Each suffix item is an action or a two-port batch. Both offers remain
    # stable through first response; select current round robin turn first.
    steps=[]
    for a in prefix:
        steps.append((a,))
    steps.extend(suffix)
    state=initial()
    count=sum(len(v) for v in steps)
    write_decimal(f,kind,count)
    for batch in steps:
        offers={a.port:a for a in batch}
        order=(tuple(offers) if len(offers)==1 else (state.turn,1-state.turn))
        for p in order:
            a=offers[p]
            mask=sum(1<<v for v in offers)
            a0=offers.get(0,Action(0,0,0,0));a1=offers.get(1,Action(1,0,0,0))
            state,t=transition(state,a,words)
            write_decimal(f,mask,a0.write,a0.addr,a0.value,a1.write,a1.addr,a1.value,p,
                         t.response,t.intervals,t.ownership,t.copies,t.eviction,t.dirty_read,t.local_hit)
            del offers[p]
    # Snapshot all states/valid tags/valid cache words and complete backing RAM.
    write_decimal(f,state.turn)
    for v in state.resident:
        if v is None:write_decimal(f,I,0,*([0]*words))
        else:
            line,st=v
            write_decimal(f,st,line//SETS,*state.latest[line*words:(line+1)*words])
    write_decimal(f,*state.memory)
    return count

def generate(words,path):
    alphabet,reps,depths=explore(words)
    total=len(reps)*(len(alphabet)+2)
    # Complete closure over declared alphabet; two fixed contention probes
    # for every reference state, with alphabet actions and no new values.
    edge_count=len(reps)*len(alphabet)
    probe_count=len(reps)*2
    executed=0
    transitions=Counter()
    with path.open("w",encoding="ascii",newline="\n") as f:
        write_decimal(f,total)
        for state,prefix in reps.items():
            for a in alphabet:
                dst,info=transition(state,a,words)
                if dst not in reps:
                    raise RuntimeError("reference closure invariant")
                transitions[(info.local_hit,info.eviction,info.dirty_read,info.copies)]+=1
                executed+=write_trace(f,prefix,((a,),),words,0)
            for batch in ((action(0,1,0),action(1,0,1)),
                          (action(0,1,4*words),action(1,1,0))):
                executed+=write_trace(f,prefix,(batch,),words,1)
    print(f"MODEL words={words} states={len(reps)} closure_depth={max(depths)} edges={edge_count} probes={probe_count} traces={total} actions={executed} transition_classes={len(transitions)}")
    print("DEPTH "+" ".join(f"{k}:{v}" for k,v in sorted(depths.items())))
    print("CLASSES "+" ".join(f"{''.join(map(str,k))}:{v}" for k,v in sorted(transitions.items())))

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--words",type=int,choices=(2,4),required=True)
    p.add_argument("output",type=Path)
    args=p.parse_args()
    generate(args.words,args.output)
