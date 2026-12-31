// Intended for insertion inside mesi_scalable; reset-once contract.
reg fm_started = 0;
(* anyconst *) reg [AW-1:0] fm_watch;
reg [DW-1:0] fm_golden;
wire [AW-OFF-1:0] fm_line = fm_watch >> OFF;
wire [NT-1:0] fm_valid, fm_dirty;
always @(posedge clk) begin
  fm_started <= 1;
  assume(rst == !fm_started);
  if (rst) fm_golden <= 0;
  else if (finish && store && a == fm_watch) fm_golden <= d;
  if (fm_started) begin
    if (!(|fm_dirty))
      assert(mem[fm_line][(fm_watch%LINE_WORDS)*DW+:DW] == fm_golden);
    if (finish && line == fm_line)
      assert(refill[(fm_watch%LINE_WORDS)*DW+:DW] == fm_golden);
    if (!$past(rst)) begin
      if ($past(finish)) begin
        assert(resp_valid == ({{(PORTS-1){1'b0}},1'b1} << $past(port_id)));
        if ($past(a)==fm_watch)
          assert(resp_data[DW*$past(port_id)+:DW] == fm_golden);
      end else assert(resp_valid == 0);
    end
  end
end
genvar fm_i, fm_j;
generate for (fm_i=0; fm_i<NT; fm_i=fm_i+1) begin : fm_slot
  assign fm_valid[fm_i] = state[fm_i]!=I && tags[fm_i]==fm_line;
  assign fm_dirty[fm_i] = fm_valid[fm_i] && (state[fm_i]==M || state[fm_i]==O);
  always @(posedge clk) if (fm_started && state[fm_i]!=I) begin
    assert(state[fm_i]<=O);
    if (PROTOCOL==0) assert(state[fm_i]!=E);
    if (PROTOCOL!=2) assert(state[fm_i]!=O);
    assert(tags[fm_i]%SETS==(fm_i/WAYS)%SETS);
    if (fm_valid[fm_i])
      assert(cache[fm_i][(fm_watch%LINE_WORDS)*DW+:DW]==fm_golden);
  end
  for (fm_j=fm_i+1; fm_j<NT; fm_j=fm_j+1) begin : fm_pair
    always @(posedge clk) if (fm_started && state[fm_i]!=I &&
      state[fm_j]!=I && tags[fm_i]==tags[fm_j]) begin
      assert(fm_i/(SETS*WAYS)!=fm_j/(SETS*WAYS));
      assert(state[fm_i]==S || state[fm_i]==O);
      assert(state[fm_j]==S || state[fm_j]==O);
      assert(!(state[fm_i]==O && state[fm_j]==O));
    end
  end
end endgenerate

// Count grants to other requesters, not elapsed cycles. Withdrawal resets
// the obligation; arbitrary external stalls remain legal.
genvar fm_p;
generate if (ARB==0) begin : fm_rr
  for (fm_p=0; fm_p<PORTS; fm_p=fm_p+1) begin : fm_wait
    reg [PW:0] bypass;
    always @(posedge clk) begin
      if (rst || !req_valid[fm_p] || req_ready[fm_p]) bypass <= 0;
      else if (accept) bypass <= bypass + 1'b1;
      if (fm_started) assert(bypass < PORTS);
    end
  end
end endgenerate
wire [CW:0] fm_rank = !bus_busy ? 0 :
    {1'b0,left} + (phase==EVICT ? {1'b0,refill_time} : 0);
always @(posedge clk) if (fm_started) begin
  assert(phase==IDLE || phase==EVICT || phase==SNOOP);
  assert(accept == (!rst && !bus_busy && |req_valid));
  assert((req_ready & ~req_valid)==0);
  assert((req_ready & (req_ready-1'b1))==0);
  if (bus_busy) begin
    assert(left>0 && refill_time>0);
    assert(fm_rank>0);
  end
  if (!$past(rst) && $past(bus_busy)) begin
    if ($past(stall)) assert(fm_rank==$past(fm_rank));
    else assert(fm_rank+1'b1==$past(fm_rank));
  end
end
