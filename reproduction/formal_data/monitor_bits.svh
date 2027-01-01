// Insert in a disposable copy of mesi_multi. The ghost word changes only at
// a response observed at the public interface, independently of internal events.
 reg fd_started=0,fd_pending=0,fd_write;
 reg [PORTS-1:0] fd_port=0;
 reg [5:0] fd_addr=0;
 reg [1:0] fd_data=0,fd_gold=0;
 (* anyconst *) reg [5:0] fd_watch;
 wire fd_watched_write=|resp_valid && fd_pending && fd_write && fd_addr==fd_watch;
 wire [1:0] fd_live_gold=fd_watched_write ? fd_data : fd_gold;
 wire [1:0] fd_slot=fd_watch[OFFSET+:2];
 wire [TAG_BITS-1:0] fd_tag=fd_watch[5:OFFSET+2];
 wire [OFFSET-1:0] fd_word=fd_watch[OFFSET-1:0];
 reg fd_dirty;
 integer fd_i,fd_j;
 always @* begin
  fd_dirty=0;
  for(fd_i=0;fd_i<PORTS;fd_i=fd_i+1)
   if(state[fd_i][fd_slot]==M && tags[fd_i][fd_slot]==fd_tag) fd_dirty=1;
 end
 always @(posedge clk) begin
  if(!fd_started) assume(rst);
  fd_started<=1;
  if(fd_started) begin
   if(|resp_valid) begin
    assert(fd_pending);
    assert(resp_valid==fd_port);
    for(fd_j=0;fd_j<PORTS;fd_j=fd_j+1) if(resp_valid[fd_j]) begin
     if(fd_write) assert({resp_data[32*fd_j+31],resp_data[32*fd_j]}==fd_data);
     else if(fd_addr==fd_watch) assert({resp_data[32*fd_j+31],resp_data[32*fd_j]}==fd_gold);
    end
   end
   for(fd_j=0;fd_j<PORTS;fd_j=fd_j+1)
    if(state[fd_j][fd_slot]!=I && tags[fd_j][fd_slot]==fd_tag)
     assert({cache[fd_j][fd_slot][32*fd_word+31],cache[fd_j][fd_slot][32*fd_word]}==fd_live_gold);
   if(!fd_dirty) assert({mem[fd_watch[5:OFFSET]][32*fd_word+31],mem[fd_watch[5:OFFSET]][32*fd_word]}==fd_live_gold);
  end
  if(rst) begin
   fd_pending<=0; fd_port<=0; fd_addr<=0; fd_write<=0; fd_data<=0; fd_gold<=0;
  end else begin
   if(fd_watched_write) fd_gold<=fd_data;
   if(|resp_valid) fd_pending<=0;
   if(|req_ready) begin
    fd_pending<=1; fd_port<=req_ready;
    for(fd_j=0;fd_j<PORTS;fd_j=fd_j+1) if(req_ready[fd_j]) begin
     fd_addr<=req_addr[6*fd_j+:6]; fd_write<=req_write[fd_j]; fd_data<={req_data[32*fd_j+31],req_data[32*fd_j]};
    end
   end
  end
 end
