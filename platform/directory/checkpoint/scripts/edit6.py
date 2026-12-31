def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('formal/l1.svh',[
("      assert(state[aset]==I || (wr && state[aset]==S && tags[aset]==aline));\n","      assert(state[aset]==I);\n"),
])
sub('formal/bank.svh',[
("assign f_pend=pend;","assign f_pend=pend; assign f_closed=closed;"),
("    if(fsm!=IDLE) assert(line%BANKS==INDEX);\n","""    if(fsm!=IDLE) assert(line%BANKS==INDEX);
    if(closed) assert(fsm==GRANT && left==0 && kind!=PUTM && RIDE!=0);
"""),
("    else if($past(fsm)!=PROBE) assert(f_stage<$past(f_stage));\n","""    // Each rider cycle removes one member of a fixed set.
    else if($past(riding)) assert(fsm==GRANT && closed && $past(|(ride_set & ride_bit)) &&
        riders==$past(ride_set & ~ride_bit));
    else if($past(fsm)!=PROBE) assert(f_stage<$past(f_stage));
"""),
("    else if(|rq_take) bypass<=bypass+1'b1;","    else if(|rq_take && fsm==IDLE) bypass<=bypass+1'b1;"),
])
s=open('formal/bank.svh').read()
s+="""generate for(f_p=0;f_p<PORTS;f_p=f_p+1) begin : f_ride
  wire same=rq_valid[f_p] && rq_line[(AW-OFF)*f_p+:AW-OFF]==line;
  wire [1:0] type_p=rq_type[2*f_p+:2];
  // Set members still wait here for this line, so no reply goes astray.
  always @(posedge clk) if(f_started && closed && riders[f_p])
    assert(same && f_p!=src && (kind==GETM ? type_p!=PUTM : type_p==GETS));
  // A same-line access waiting when a store transaction starts completes
  // within that transaction, however many cores contend.
  reg owed=0;
  always @(posedge clk) begin
    if(rst || rq_take[f_p]) owed<=0;
    else if(fsm==LOOKUP) owed<=RIDE%2==1 && kind==GETM && same && type_p!=PUTM;
    if(f_started && owed) begin
      assert(fsm>=PROBE && fsm<=GRANT && kind==GETM && same && type_p!=PUTM);
      if(closed) assert(riders[f_p]);
    end
  end
end endgenerate
"""
open('formal/bank.svh','w').write(s)
sub('formal/top.svh',[
("wire [BANKS-1:0] fb_owned, fb_sup;","wire [BANKS-1:0] fb_owned, fb_sup, fb_closed;"),
("wire h_owned=fb_owned[fh], h_sup=fb_sup[fh];","wire h_owned=fb_owned[fh], h_sup=fb_sup[fh], h_closed=fb_closed[fh];"),
("    // Home memory is current unless a dirty copy or a forwarded store exists.\n    if(!f_dirty && !(h_get && h_kind==1 && h_sup))","    // Home memory is current unless a dirty copy, a forwarded store or a\n    // rider's store exists. The last two live in the pending grant.\n    if(!f_dirty && !(h_get && h_kind==1 && (h_sup || h_closed)))"),
("""    if(f_s[fp]) assert(probed || (!h_owned && h_info[fp/GRAIN]) ||
                       (src && h_kind==1 && h_after));
    if(f_s[fp] && h_after && h_kind==1) assert(probed || src);
""","""    if(f_s[fp]) assert(probed || (!h_owned && h_info[fp/GRAIN]));
    if(f_s[fp] && h_after && h_kind==1) assert(probed);
"""),
("""  cover(h_get && h_kind==1 && h_fsm==5 && |h_info && f_s[h_src]);           // upgrade keeps S
  cover(|h_pend && h_fsm==2 && h_kind==1 && |(f_s & h_pend) && |(f_pending & h_pend)); // lost upgrade
""","""  if(RIDE%2==1) begin
    cover(|(ev_ride & f_commit) && h_sup);                                  // store rides on a dirty forward
    cover(|(ev_ride & f_load) && h_closed && f_golden!=0);                   // load rides after a store rider
  end
  if(RIDE/2==1) cover(h_get && h_kind==0 && h_closed && f_golden!=0);         // reader rides, E becomes S
"""),
])
sub('formal/run.py',[
("HOLD=0, GAP=0).items()","HOLD=0, GAP=0, RIDE=3).items()"),
('PROTOCOL HOLD GAP".split()','PROTOCOL HOLD GAP RIDE".split()'),
('"output wire f_owned,f_sup"','"output wire f_owned,f_sup,f_closed"'),
('("f_sup", "fb_sup[b]"),','("f_sup", "fb_sup[b]"), ("f_closed", "fb_closed[b]"),'),
('"PROTOCOL=1, OFF=1\\n", "PROTOCOL=1, OFF=1, INDEX=0\\n"','"PROTOCOL=1, OFF=1,\\n", "PROTOCOL=1, OFF=1, INDEX=0,\\n"'),
('".OFF(OFF)) bank(", ".OFF(OFF),.INDEX(b)) bank("','".RIDE(RIDE)) bank(", ".RIDE(RIDE),.INDEX(b)) bank("'),
])
