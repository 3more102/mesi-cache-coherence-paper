 // Invariant over one arbitrary word; memory may be stale only while
 // an M holder exists. Update the reference at local or snoop retirement.
 (* anyconst *) reg [1:0] watch;
 wire [5:0] wa = {2'b0,watch[1],2'b0,watch[0]};
 reg [31:0] golden;
 wire valid0 = state[0][0]!=I && tags[0][0]==wa[5:3];
 wire valid1 = state[1][0]!=I && tags[1][0]==wa[5:3];
 wire m0 = valid0 && state[0][0]==M;
 wire m1 = valid1 && state[1][0]==M;
 wire [5:0] committed_addr = f_local ? in_addr : addr;
 wire committed_store = f_local ? req_write[selected] : wr;
 wire [31:0] store_data = f_local ? in_value : value;
 wire [31:0] returned = resp_valid[0] ? resp_data[31:0] : resp_data[63:32];
 always @(posedge clk) begin
   if (rst) golden <= 0;
   else if ((f_local || f_done) && committed_store && committed_addr==wa)
     golden <= store_data;
   if (f_started) begin
     if (valid0 && valid1) assert(state[0][0]==S && state[1][0]==S);
     if (valid0) assert(load_word(cache[0][0],wa[0])==golden);
     if (valid1) assert(load_word(cache[1][0],wa[0])==golden);
     if (!m0 && !m1) assert(load_word(mem[wa[5:1]],wa[0])==golden);
     if (f_done && addr[5:1]==wa[5:1])
       assert(load_word(refill,wa[0])==golden);
     if (!$past(rst)) begin
       if (|resp_valid && $past(committed_addr)==wa) assert(returned==golden);
     end
     cover(valid0 && valid1);
     cover(valid0 && state[0][0]==E);
     cover(m0);
     cover(f_evict && m0);
     cover(f_done && dirty_peer && !wr && addr==wa);
     cover(f_done && dirty_peer && wr && addr==wa);
     cover(f_local && req_write[selected] && state[selected][0]==E);
     cover(f_grant && (&req_valid) && turn==1);
     cover(f_grant && req_write[selected] && hit && state[selected][0]==S);
   end
 end
