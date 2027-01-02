def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('mutations.py',[
('''    "fill-drops-store": (L1, "if(wr) filled[aword*DW+:DW]=value;", ""),
''','''    "fill-drops-store": (L1, "if(wr) filled[aword*DW+:DW]=value;", ""),
    # Concurrency between probes, replies and the core.
    "close-on-first-reply": (BANK, "if((pend & ~pr_ready)==0) begin", "if(pr_ready!=0) begin"),
    "probe-misses-victim": (L1, "wire pr_vb=vb_valid && vb_line==pr_line;", "wire pr_vb=1'b0;"),
    "hit-during-probe": (L1, "assign req_ready=want_core && !pr_ready;", "assign req_ready=want_core;"),
    # Riding.
    "rider-store-lost": (BANK, "end else if(rq_type[2*rider+:2]==GETM)\\n", "end else if(1'b0)\\n"),
    "upgrade-keeps-copy": (L1, "before it arrives.\\n                    state[rset]<=I;", "before it arrives.\\n                    if(!hit) state[rset]<=I;"),
    "rider-not-recorded": (BANK, "|(one<<(rider/GRAIN));", ";"),
    "reader-rides-on-exclusive": (BANK, "                        gr_state<=S;\\n                        owned[x]<=0;", "                        owned[x]<=0;"),
    "rider-keeps-line": (BANK, "kind==GETM ? I : S;", "S;"),
'''),
('''    "fixed-priority-bank":''','''    "open-rider-set": (BANK, "wire [PORTS-1:0] ride_set=closed ? riders : elig;", "wire [PORTS-1:0] ride_set=elig;"),
    "rider-left-behind": (BANK, "assign elig[g]=RIDE!=0 &&", "assign elig[g]=g!=0 && RIDE!=0 &&"),
    "lost-request": (BANK, "if(!rst && fsm==IDLE && any) rq_take[choice]=1;\\n", "if(!rst && fsm==IDLE && any) rq_take[choice]=1;\\n        if(!rst && fsm==UNBLOCK) rq_take[choice]=any;\\n"),
    "stuck-bank": (BANK, "UNBLOCK: if(left==0) fsm<=IDLE;", "UNBLOCK: if(left==0 && !any) fsm<=IDLE;"),
    "fixed-priority-bank":'''),
])
sub('mutants.py',[
("CONFIGS = [dict(P=4, BANKS=2, SETS=2, L=2, A=5, WL=9, N=600, GAPS=g, SEED=s)\n","CONFIGS = [dict(P=4, BANKS=2, SETS=2, L=2, A=5, WL=9, N=600, GAPS=g, SEED=s, RIDE=3)\n"),
])
sub('formal/matrix.py',[
('PROVE = ["", ','PROVE = ["", "--RIDE 0", "--RIDE 1", '),
('"--PORTS 4", "--PORTS 4 --GRAIN 2",','"--PORTS 4", "--PORTS 4 --RIDE 0", "--PORTS 4 --GRAIN 2",'),
('"--PORTS 8 --BANKS 2 --GRAIN 4", "--PORTS 8 --BANKS 2"]','"--PORTS 4 --BANKS 2 --HOLD 3 --GAP 2",\n         "--PORTS 8", "--PORTS 8 --BANKS 2 --GRAIN 4", "--PORTS 8 --BANKS 2"]'),
("PROVE[:6]","PROVE[:8]"),
("--mode cover --depth 24 {SMALL}","--mode cover --depth 20 {SMALL}"),
])
sub('verify.sh',[
("        queue ARCH=1 P=2 SETS=1","""        for ride in 1 2 3; do
            queue ARCH=2 P=4 BANKS=2 SETS=2 L=2 A=5 WL=9 N=400 SEED=$seed GAPS=$gaps RIDE=$ride
        done
        queue ARCH=2 P=8 BANKS=2 SETS=2 L=4 A=5 HOP=2 M=2 GRAIN=2 HOLD=12 GAP=2 WL=9 N=200 SEED=$seed GAPS=$gaps RIDE=3
        queue ARCH=2 P=8 BANKS=1 SETS=1 L=4 A=4 WL=9 N=200 SEED=$seed GAPS=$gaps RIDE=3 PROTO=0
        queue ARCH=2 P=32 BANKS=8 SETS=4 L=4 A=7 WL=9 N=60 SEED=$seed GAPS=$gaps RIDE=3
        queue ARCH=1 P=2 SETS=1"""),
("for wl in 0 1 2 3 4 5 6 7 8; do","for wl in 0 1 2 3 4 5 6 7 8 10 11 12 13 14 15; do"),
("WL=$wl N=150 HOLD=32 GAP=6\n","WL=$wl N=150 RIDE=3\n    queue ARCH=2 P=8 BANKS=4 SETS=16 A=9 WL=$wl N=150 HOLD=32 GAP=2 RIDE=3\n"),
("|parallel)$/","|parallel|rides)$/"),
(" parallel=%d\\n\","," parallel=%d rides=%d\\n\","),
(',s["parallel"]}',',s["parallel"],s["rides"]}'),
])
