// Inserted in dir_bank by run.py.
wire [AW-OFF-1:0] f_wl=f_watch>>OFF;
wire [OFF:0] f_ww=f_watch%LINE_WORDS;
wire [XW-1:0] f_wx=f_wl/BANKS;
assign f_owned=owned[f_wx];
assign f_info=info[f_wx];
assign f_memw=mem[f_wx][f_ww*DW+:DW];
assign f_grw=gr_data[f_ww*DW+:DW];
assign f_dataw=data[f_ww*DW+:DW];
assign f_line=line; assign f_fsm=fsm; assign f_src=src; assign f_kind=kind;
assign f_riders=riders; assign f_turn=turn; assign f_left=left;
assign f_pend=pend; assign f_closed=closed; assign f_gs=gr_state; assign f_sup=supplied_q;
reg f_started=0;
always @(posedge clk) begin
  f_started<=1;
  if(f_started) begin
    assert(fsm<=UNBLOCK);
    assert(turn<PORTS && src<PORTS && kind<=PUTM);
    if(fsm>=PROBE) assert(fsm==MEMORY ? left<MEM_CYCLES : left<HOP);
    assert(left<=HOP+MEM_CYCLES);
    assert((rq_take & (rq_take-1'b1))==0 && (rq_take & ~rq_valid)==0);
    if(fsm==PROBE) assert(pend!=0 && !pend[src]);
    if(fsm==PROBE || fsm==ACK || fsm==UNBLOCK) assert(kind!=PUTM);
    if(fsm>=PROBE) assert(pr_inv==(kind==GETM));
    if(fsm>=PROBE && kind==GETM) assert(gr_state==M);
    if(fsm>=PROBE && kind==GETS) assert(gr_state==S || gr_state==E);
    if((fsm==PROBE || fsm==ACK) && kind==GETS) assert(gr_state==S);
    if(fsm!=IDLE) assert(line%BANKS==INDEX);
    if(closed) assert(fsm==GRANT && left==0 && kind!=PUTM && RIDE!=0);
    // The set is fixed once the first rider is served.
    if(closed) assert(ride_set==riders);
  end
end
// Progress lemmas. Remaining work falls every cycle except while a probe
// waits for its L1. README.md composes these with the L1 lemma.
wire [2:0] f_stage=fsm==IDLE ? 0 : 3'd7-fsm;
always @(posedge clk) if(f_started && !$past(rst)) begin
  if($past(fsm!=IDLE)) begin
    if($past(left!=0) && $past(fsm)!=LOOKUP) assert(fsm==$past(fsm) && left+1'b1==$past(left));
    // Each rider cycle removes one member of a fixed set.
    else if($past(riding)) assert(fsm==GRANT && closed && $past(|(ride_set & ride_bit)) &&
        riders==$past(ride_set & ~ride_bit));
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
