 // Inserts immediately before the original endmodule. Synchronous reset
 // establishes the initial state. Every subsequent input is unconstrained
 // except for the address and data projections in the data harness.
 reg f_started = 0;
 always @(posedge clk) begin
   f_started <= 1;
   assume(rst == !f_started);
 end
 wire f_grant = |req_ready;
 wire f_done = (phase==SNOOP && left==1);
 wire f_evict = (phase==EVICT && left==1);
 wire f_local = f_grant && hit && (!req_write[selected] || state[selected][in_set]!=S);
 wire [PORTS-1:0] f_reply = f_local ? req_ready :
                          f_done ? (1'b1 << owner) : 0;
 // The distance to IDLE decreases on every busy cycle. Arbitration
 // cannot bypass a continuously pending port twice on the two-port RTL.
 wire [31:0] f_rank = phase==IDLE ? 0 : (phase==EVICT ? LAT+left : left);
 always @(posedge clk) if (f_started) begin
   assert(phase==IDLE || phase==EVICT || phase==SNOOP);
   assert(turn==0 || turn==1);
   assert(owner==0 || owner==1);
   assert(phase==IDLE || (left>=1 && left<=LAT));
   if (phase==SNOOP) assert(state[owner][slot]!=M);
   if (phase==EVICT) assert(state[owner][slot]==M && tags[owner][slot]!=addr[5:3]);
   assert(f_rank <= 2*LAT);
   assert((req_ready & ~req_valid)==0);
   assert(req_ready!=2'b11);
   if (req_ready[0]) assert(selected==0);
   if (req_ready[1]) assert(selected==1);
   assert(f_grant == (phase==IDLE && |req_valid));
   if (phase==IDLE && req_valid[turn]) assert(req_ready[turn]);
   if (!$past(rst)) begin
     if ($past(req_ready[0])) assert(turn==1);
     if ($past(req_ready[1])) assert(turn==0);
     if (!$past(f_grant)) assert(turn==$past(turn));
     if ($past(phase==IDLE && (!f_grant || f_local))) assert(!bus_busy);
     if ($past(bus_busy)) begin
       assert(f_rank+1 == $past(f_rank));
       assert(owner==$past(owner));
       assert(addr==$past(addr) && wr==$past(wr) && value==$past(value));
     end
     if ($past(f_grant && !f_local)) begin
       assert(bus_busy && owner==$past(selected));
       assert(left==LAT);
       assert(addr==$past(in_addr) && wr==$past(req_write[selected]) && value==$past(in_value));
     end
     assert(writeback==$past(f_evict || (f_done && dirty_peer && !wr)));
     assert(invalidation==$past(f_done && wr && (|match_peer)));
     assert(ownership==$past(f_done && wr));
     assert(resp_valid==$past(f_reply));
     assert(local_hit==$past(f_local));
   end
 end
 genvar fi;
 generate for (fi=0; fi<4; fi=fi+1) begin : pairwise
   always @(posedge clk) if (f_started)
     if (state[0][fi]!=I && state[1][fi]!=I && tags[0][fi]==tags[1][fi])
       assert(state[0][fi]==S && state[1][fi]==S);
 end endgenerate
