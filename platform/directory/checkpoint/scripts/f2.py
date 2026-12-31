import os; os.chdir('/proto/directory')
def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('formal/run.py',[
("RIDE=3, ORDERED=0)","RIDE=3, ORDERED=0, SESSION=0, LINGER=0)"),
('GAP RIDE ORDERED".split()','GAP RIDE ORDERED SESSION LINGER".split()'),
('top = once(top, ".ORDERED(ORDERED)) bank(", ".ORDERED(ORDERED),.INDEX(b)) bank(")','top = once(top, ".LINGER(LINGER)) bank(", ".LINGER(LINGER),.INDEX(b)) bank(")'),
])
sub('formal/bank.svh',[
("assign f_info=info[f_wx];\nassign f_memw=mem[f_wx][f_ww*DW+:DW];","assign f_info=known[f_wx] ? info[f_wx] : 0;\nassign f_memw=stored[f_wx] ? mem[f_wx][f_ww*DW+:DW] : 0;"),
("    assert(fsm<=UNBLOCK);\n","""    assert(SESSION!=0 || fsm<=UNBLOCK);
    // Array outputs and the working entry agree with the arrays.
    if(fsm==LOOKUP) assert(home_data==(stored[x] ? mem[x] : 0) &&
        entry==(known[x] ? info[x] : 0));
    if(fsm>LOOKUP && (fsm!=UNBLOCK || kind!=PUTM) && kind!=PUTM) assert(known[x] && now==info[x]);
    if(!known[f_wx]) assert(!owned[f_wx]);
    if(fsm==OPEN) assert(kind==GETM && idle<=LINGER);
"""),
("    if(fsm>=PROBE) assert(fsm==MEMORY ? left<MEM_CYCLES : left<HOP);\n    assert(left<=HOP+MEM_CYCLES);\n","""    if(fsm>=PROBE && fsm<=GRANT) assert(fsm==MEMORY ? left<MEM_CYCLES : left<HOP);
    if(fsm==OPEN) assert(left<SESSION);
    // The array write that ends a session is timed in UNBLOCK.
    if(fsm==UNBLOCK) assert(left<HOP || (SESSION!=0 && left<MEM_CYCLES));
    assert(left<=HOP+MEM_CYCLES || fsm==OPEN);
"""),
("    if(fsm>=PROBE && kind==GETM) assert(gr_state==M);","    if(fsm>=PROBE && kind==GETM) assert(gr_state==M);\n    if(joined && fsm!=IDLE && fsm!=LOOKUP) assert(kind==GETM && fsm>=GRANT);"),
("    if(closed) assert(fsm==GRANT && left==0 && kind!=PUTM && RIDE!=0);\n","    if(closed) assert(((fsm==GRANT && left==0) || fsm==OPEN) && kind!=PUTM && RIDE!=0);\n"),
("  if($past(fsm!=IDLE)) begin\n","""  if($past(fsm)==OPEN) begin
    // A round removes one member of a fixed set each cycle. Between rounds
    // the budget or the idle count falls, so a session ends.
    if($past(riding) && fsm==OPEN) assert(riders==$past(ride_set & ~ride_bit) && closed==(riders!=0));
    if($past(riding) && fsm!=OPEN) assert($past(hand) && fsm==(ORDERED!=0 ? IDLE : UNBLOCK));
    if($past(!riding) && fsm==OPEN) assert($past(left!=0 && idle!=0 && !(|rq_valid)) && idle<$past(idle));
    if(fsm==OPEN) assert(left==($past(left)==0 ? 0 : $past(left)-1'b1));
  end else if($past(fsm!=IDLE)) begin
"""),
("    else if($past(fsm)!=PROBE) assert(f_stage<$past(f_stage));\n","    else if($past(stay)) assert(fsm==OPEN && !closed && gr_data[0+:1]===gr_data[0+:1]);\n    else if($past(fsm)!=PROBE) assert(f_stage<$past(f_stage));\n"),
("    assert(same && f_p!=src && (kind==GETM","    assert(same && (f_p!=src || fsm==OPEN) && (kind==GETM"),
])
s=open('formal/bank.svh').read()
s=s.replace(" && gr_data[0+:1]===gr_data[0+:1]",""); s=s.replace("(fsm!=UNBLOCK || kind!=PUTM) && kind!=PUTM","kind!=PUTM")
open('formal/bank.svh','w').write(s)
sub('formal/top.svh',[
("wire h_get=h_after && h_kind!=2;\n","wire h_get=h_after && h_kind!=2;\nwire h_open=h_t && h_fsm==7;                       // line session: home has the only copy\n"),
("(h_sup || h_closed))) assert(h_mem==f_golden);","(h_sup || h_closed)) && !h_open) assert(h_mem==f_golden);\n    if(h_open) assert(!h_owned && h_info==0 && !f_dirty && f_e==0 && f_s==0 && h_gr==f_golden);"),
("fb_fsm[3*fb+:3]!=6 && fb_src","fb_fsm[3*fb+:3]!=6 && fb_fsm[3*fb+:3]!=7 && fb_src"),
("    if(own && src) assert(h_fsm==6 || h_kind==2);","    if(own && src) assert(h_fsm>=6 || h_kind==2);"),
("  if(BANKS>1) cover(&bank_busy","""  if(SESSION!=0) begin
    cover(h_open && |(ev_ride & f_commit));                                 // store served in a session
    cover(h_open && |(ev_grant & ~ev_ride) && f_golden!=0);                  // a session hands the line over
    cover(h_t && h_fsm==6 && h_kind==1 && !h_owned && f_golden!=0);           // a session ends at home
  end
  if(BANKS>1) cover(&bank_busy"""),
])
sub('formal/progress.svh',[
("  FT=4*HOP+FC*BANKS+MEM_CYCLES+FR, ","  FS=SESSION!=0 ? SESSION+PORTS+MEM_CYCLES : 0,   // one line session\n  FT=4*HOP+FC*BANKS+MEM_CYCLES+FR+FS, "),
("+3*HOP+MEM_CYCLES+FR :\n","+3*HOP+MEM_CYCLES+FR+FS :\n"),
("left+1+2*HOP+MEM_CYCLES+FR :","left+1+2*HOP+MEM_CYCLES+FR+FS :"),
("left+1+2*HOP+FR :","left+1+2*HOP+FR+FS :"),
("left+1+HOP+(fb_closed[gb] ? count : FR) : left+1;","left+1+HOP+(fb_closed[gb] ? count : FR)+FS :\n    s==7 ? (left!=0 ? left+PORTS : fb_closed[gb] ? count : 0)+1+HOP+MEM_CYCLES : left+1;"),
])
