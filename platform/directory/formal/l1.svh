// Inserted in dir_l1 by run.py. Structural invariants of one L1.
wire [AW-OFF-1:0] f_wl=f_watch>>OFF;
wire [SW-1:0] f_ws=f_wl%SETS;
wire [OFF:0] f_ww=f_watch%LINE_WORDS;
assign f_st=state[f_ws]!=I && tags[f_ws]==f_wl ? state[f_ws] : I;
assign f_word=cache[f_ws][f_ww*DW+:DW];
assign f_vb=vb_valid && vb_line==f_wl;
assign f_vbword=vb_data[f_ww*DW+:DW];
assign f_fsm=fsm;
assign fl_turn=core_turn; assign fl_hold=hold_left; assign fl_left=out_left;
assign f_pending=out_pending;
assign f_commit=!rst && ((local_hit && req_write && req_addr==f_watch) ||
    (gr_valid && fsm==WAITGET && wr && addr==f_watch));
assign f_cdata=local_hit ? req_data : value;
assign f_load=!rst && gr_valid && fsm==WAITGET && !wr && addr==f_watch;
assign f_loadword=filled[f_ww*DW+:DW];
reg f_started=0;
always @(posedge clk) begin
  f_started<=1;
  if(f_started) begin
    assert(fsm<=WAITGET);
    assert(out_left<HOP);
    if(fsm==READY) assert(!out_pending);
    if(vb_valid) assert(fsm==WAITPUT && vb_line==out_line);
    if(fsm==WAITPUT) begin
      assert(out_type==PUTM && state[aset]==I);
      assert(out_line%SETS==aset);
    end
    if(fsm==WAITGET) begin
      assert(out_type==(wr ? GETM : GETS) && out_line==aline);
      assert(state[aset]==I);
    end
    // Exactly one response per accepted request.
    if(!$past(rst)) assert(resp_valid==$past(local_hit || (gr_valid && fsm==WAITGET)));
    // A probe never loses two consecutive contested cycles to the core.
    if(!rst && $past(pr_valid && !gr_valid && !pr_ready && !defer) && !$past(rst) &&
       pr_valid && !gr_valid && !defer) assert(pr_ready);
    // A deferral is bounded: its timer restarts only on a new fill.
    assert(hold_left<=HOLD);
    if(pr_valid && defer) assert(hold_left!=0);
    if(!$past(rst) && $past(hold_left!=0 && !gr_valid)) assert(hold_left<$past(hold_left));
  end
end
genvar f_i;
generate for(f_i=0;f_i<SETS;f_i=f_i+1) begin : f_slot
  always @(posedge clk) if(f_started) begin
    assert(state[f_i]<=M);
    if(state[f_i]!=I) assert(tags[f_i]%SETS==f_i);
  end
end endgenerate
