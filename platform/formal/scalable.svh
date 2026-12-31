 // 2 interfaces x 2 sets x 1 way, 2 words per line. Full small address space.
 reg f_started = 0;
 (* anyconst *) reg [AW-1:0] watch;
 reg [DW-1:0] golden;
 wire [1:0] loc0 = {1'b0,watch[1]};
 wire [1:0] loc1 = {1'b1,watch[1]};
 wire valid0 = state[loc0]!=I && tags[loc0]==watch[AW-1:1];
 wire valid1 = state[loc1]!=I && tags[loc1]==watch[AW-1:1];
 wire f_eviction = phase==EVICT && !stall && left==1;
 wire [CW:0] rank_now = !bus_busy ? 0 : {1'b0,left} + (phase==EVICT ? refill_time : 0);
 always @(posedge clk) begin
   f_started <= 1;
   assume(rst == !f_started);
   if (rst) golden <= 0;
   else if (finish && store && a==watch) golden <= d;
   if (f_started) begin
     assert(phase==IDLE || phase==SNOOP || phase==EVICT);
     if (bus_busy) begin
       assert(saved==base);
       assert(left>0 && refill_time>0);
       assert(!accept);
       if (phase==SNOOP) assert(state[idx]!=M);
       if (phase==EVICT) assert(state[idx]==M && !hit);
     end
     if (valid0 && valid1) assert(state[loc0]==S && state[loc1]==S);
     if (valid0) assert(cache[loc0][watch[0]*DW+:DW]==golden);
     if (valid1) assert(cache[loc1][watch[0]*DW+:DW]==golden);
     if (!(valid0 && state[loc0]==M) && !(valid1 && state[loc1]==M))
       assert(mem[watch[AW-1:1]][watch[0]*DW+:DW]==golden);
     if (finish && line==watch[AW-1:1])
       assert(refill[watch[0]*DW+:DW]==golden);
     assert(accept == (!bus_busy && |req_valid));
     if (!bus_busy && req_valid[turn]) assert(req_ready[turn]);
     if (!$past(rst)) begin
       if ($past(accept)) assert(turn!= $past(selected));
       else assert(turn==$past(turn));
       if ($past(accept && !local_access)) begin
         assert(bus_busy && owner==$past(selected));
         assert(a==$past(a) && d==$past(d) && store==$past(store));
       end
       if ($past(bus_busy && !finish)) begin
         assert(bus_busy && owner==$past(owner));
         assert(a==$past(a) && d==$past(d) && store==$past(store));
       end
       if ($past(finish || (!bus_busy && !accept))) assert(!bus_busy);
       if ($past(bus_busy))
         assert(rank_now + ($past(stall) ? 0 : 1)==$past(rank_now));
       if ($past(finish)) begin
         assert(resp_valid==($past(port_id) ? 2'b10 : 2'b01));
         if ($past(a)==watch) assert(resp_data[DW*$past(port_id)+:DW]==golden);
       end else assert(resp_valid==0);
       assert(writeback==$past(f_eviction || (finish && bus_busy && flush)));
       assert(forwarded==$past(finish && bus_busy && !hit && copies!=0));
     end
   end
   if (f_started) begin
     cover(f_eviction && golden!=0);
     cover(finish && dirty_peer && !store && a==watch && golden!=0);
     cover(finish && dirty_peer && store);
     cover(bus_busy && stall);
     cover(accept && extra_delay==255);
   end
 end
 genvar fi;
 generate for (fi=0;fi<4;fi=fi+1) begin : check_slot
   always @(posedge clk) if (f_started && state[fi]!=I) begin
     assert(state[fi]<=M);
     assert(tags[fi][0]==fi%2);
   end
 end endgenerate
