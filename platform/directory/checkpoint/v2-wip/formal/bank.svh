// Inserted in dir_bank by run.py.
wire [AW-OFF-1:0] f_wl=f_watch>>OFF;
wire [OFF:0] f_ww=f_watch%LINE_WORDS;
wire [XW-1:0] f_wx=f_wl/BANKS;
assign f_owned=owned[f_wx];
assign f_info=known[f_wx] ? info[f_wx] : 0;
assign f_memw=stored[f_wx] ? mem[f_wx][f_ww*DW+:DW] : 0;
assign f_grw=gr_data[f_ww*DW+:DW];
assign f_dataw=data[f_ww*DW+:DW];
assign f_line=line; assign f_fsm=fsm; assign f_src=src; assign f_kind=kind;
assign f_riders=riders; assign f_turn=turn; assign f_left=left;
assign f_pend=pend; assign f_closed=closed; assign f_gs=gr_state; assign f_sup=supplied_q;
reg f_started=0;
always @(posedge clk) begin
  f_started<=1;
  if(f_started) begin
    assert(SESSION!=0 || fsm<=UNBLOCK);
    // Array outputs and the working entry agree with the arrays.
    if(fsm==LOOKUP) assert(home_data==(stored[x] ? mem[x] : 0) &&
        entry==(known[x] ? info[x] : 0));
    if(fsm>LOOKUP && kind!=PUTM) assert(known[x] && entry==info[x]);
    if(!known[f_wx]) assert(!owned[f_wx]);
    if(fsm==OPEN) begin
      assert(kind==GETM && idle<=LINGER);
      assert(!owned[x] && entry==0);
    end
    // A handover transfers an already-exclusive line. A read is not eligible
    // for this shortcut; it must get the normal clean grant.
    if(hand) assert(rq_type[2*rider+:2]==GETM);
    if(fsm==OPEN && closed) assert(riders!=0);
    assert(turn<PORTS && src<PORTS && kind<=PUTM);
    if(fsm>=PROBE && fsm<=GRANT) assert(fsm==MEMORY ? left<MEM_CYCLES : left<HOP);
    if(fsm==OPEN) assert(left<SESSION);
    // The array write that ends a session is timed in UNBLOCK.
    if(fsm==UNBLOCK) assert(left<HOP || (SESSION!=0 && left<MEM_CYCLES));
    assert(left<=HOP+MEM_CYCLES || fsm==OPEN);
    assert((rq_take & (rq_take-1'b1))==0 && (rq_take & ~rq_valid)==0);
    if(fsm==PROBE) assert(pend!=0 && !pend[src]);
    if(fsm==PROBE || fsm==ACK || fsm==UNBLOCK) assert(kind!=PUTM);
    if(fsm>=PROBE) assert(pr_inv==(kind==GETM));
    if(fsm>=PROBE && kind==GETM) assert(gr_state==M);
    if(joined && fsm!=IDLE && fsm!=LOOKUP) assert(kind==GETM && fsm>=GRANT);
    if(fsm>=PROBE && kind==GETS) assert(gr_state==S || gr_state==E);
    if((fsm==PROBE || fsm==ACK) && kind==GETS) assert(gr_state==S);
    if(fsm!=IDLE) assert(line%BANKS==INDEX);
    if(closed) assert(((fsm==GRANT && left==0) || fsm==OPEN) && kind!=PUTM && RIDE!=0);
    // The set is fixed once the first rider is served.
    if(closed) assert(ride_set==riders);
  end
end
// Progress lemmas. Remaining work falls every cycle except while a probe
// waits for its L1. README.md composes these with the L1 lemma.
wire [2:0] f_stage=fsm==IDLE ? 0 : 3'd7-fsm;
always @(posedge clk) if(f_started && !$past(rst)) begin
  if($past(fsm)==OPEN) begin
    // A round removes one member of a fixed set each cycle. Between rounds
    // the budget or the idle count falls, so a session ends.
    if($past(riding) && fsm==OPEN) assert(riders==$past(ride_set & ~ride_bit) && closed==(riders!=0));
    if($past(riding) && fsm!=OPEN) assert($past(hand) && fsm==(ORDERED!=0 ? IDLE : UNBLOCK));
    if($past(!riding) && fsm==OPEN) assert($past(left!=0 && idle!=0 && !(|rq_valid)) && idle<$past(idle));
    if(fsm==OPEN) assert(left==($past(left)==0 ? 0 : $past(left)-1'b1));
  end else if($past(fsm!=IDLE)) begin
    if($past(left!=0) && $past(fsm)!=LOOKUP) assert(fsm==$past(fsm) && left+1'b1==$past(left));
    // Each rider cycle removes one member of a fixed set.
    else if($past(riding)) assert(fsm==GRANT && closed && $past(|(ride_set & ride_bit)) &&
        riders==$past(ride_set & ~ride_bit));
    else if($past(stay)) assert(fsm==OPEN && !closed);
    else if($past(fsm)!=PROBE) assert(f_stage<$past(f_stage));
    else assert(f_stage<$past(f_stage) || pend==$past(pend & ~pr_ready));
  end else assert(fsm==($past(|rq_valid) ? LOOKUP : IDLE));
end
genvar f_p;
generate for(f_p=0;f_p<PORTS;f_p=f_p+1) begin : f_rr
  // Grants to others while p waits here. The cyclic distance pays for them.
  reg [PW:0] bypass=0;
  wire [PW:0] dist=f_p>=turn ? f_p-turn : f_p+PORTS-turn;
  always @(posedge clk) begin
    if(rst || !rq_valid[f_p] || rq_take[f_p]) bypass<=0;
    else if(|rq_take && fsm==IDLE) bypass<=bypass+1'b1;
    if(f_started) assert(bypass+dist<PORTS);
  end
end endgenerate
generate for(f_p=0;f_p<PORTS;f_p=f_p+1) begin : f_ride
  wire same=rq_valid[f_p] && rq_line[(AW-OFF)*f_p+:AW-OFF]==line;
  wire [1:0] type_p=rq_type[2*f_p+:2];
  // Set members still wait here for this line, so no reply goes astray.
  always @(posedge clk) if(f_started && closed && riders[f_p])
    assert(same && (f_p!=src || fsm==OPEN) && (kind==GETM ? type_p!=PUTM : type_p==GETS));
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
