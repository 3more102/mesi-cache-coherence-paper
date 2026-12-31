#!/usr/bin/env python3
"""Independent concrete cache-line reference versus the abstract exploration."""
from generate_exhaustive_traces import explore,transition,action
from dataclasses import dataclass

@dataclass(frozen=True)
class Line:
    number:int
    mode:int
    data:tuple[int,...]

def concrete(state,words):
    lines=[None if v is None else Line(v[0],v[1],
            tuple(state.latest[v[0]*words:(v[0]+1)*words])) for v in state.resident]
    return lines,list(state.memory)

def apply(lines,memory,a,words):
    line,offset=divmod(a.addr,words);ix=a.port*4+line%4
    prior=lines[ix]
    # Read old cache-line data explicitly rather than global architecture.
    hit=prior is not None and prior.number==line
    local=hit and (not a.write or prior.mode in (2,3))
    eviction=dirtyread=copies=own=0
    if local:
        payload=list(prior.data);mode=3 if a.write else prior.mode
    else:
        if prior is not None and prior.number!=line and prior.mode==3:
            memory[prior.number*words:(prior.number+1)*words]=prior.data
            eviction=1
        other=4*(1-a.port)+line%4
        peer=lines[other]
        if peer is not None and peer.number==line:
            payload=list(peer.data)
            if a.write:
                lines[other]=None;copies=1
            else:
                if peer.mode==3:
                    memory[line*words:(line+1)*words]=peer.data
                    dirtyread=1
                lines[other]=Line(line,1,peer.data)
            mode=1
        else:
            payload=list(memory[line*words:(line+1)*words]);mode=2
        if a.write:mode=3;own=1
    if a.write:payload[offset]=a.value
    lines[ix]=Line(line,mode,tuple(payload))
    return (payload[offset],0 if local else 1+eviction,own,copies,eviction,dirtyread,int(local))

def compare(lines,memory,state,words):
    assert memory==list(state.memory)
    assert tuple(None if v is None else (v.number,v.mode) for v in lines)==state.resident
    # Reconstruct architecture from backing memory plus unique dirty owner.
    reconstructed=list(memory)
    for line in lines:
        if line is not None and line.mode==3:
            reconstructed[line.number*words:(line.number+1)*words]=line.data
    assert tuple(reconstructed)==state.latest
    for line in lines:
        if line is not None:
            assert tuple(reconstructed[line.number*words:(line.number+1)*words])==line.data

def run(words):
    alphabet,reps,depths=explore(words)
    count=probes=0
    for state in reps:
        for a in alphabet:
            lines,memory=concrete(state,words)
            got=apply(lines,memory,a,words)
            expected,t=transition(state,a,words)
            assert got==tuple(vars(t).values())
            compare(lines,memory,expected,words)
            assert expected in reps
            count+=1
        for batch in ((action(0,1,0),action(1,0,1)),(action(0,1,4*words),action(1,1,0))):
            lines,memory=concrete(state,words)
            nxt=state
            for p in (state.turn,1-state.turn):
                got=apply(lines,memory,batch[p],words)
                nxt,t=transition(nxt,batch[p],words)
                assert got==tuple(vars(t).values())
                compare(lines,memory,nxt,words)
            assert nxt in reps
            probes+=1
    print(f"PASS concrete words={words} states={len(reps)} single_edges={count} paired_probes={probes}")

if __name__=="__main__":
    for width in (2,4):run(width)
