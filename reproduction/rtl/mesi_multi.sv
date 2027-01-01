`timescale 1ns/1ps
// Parameterized experimental snooping model. Supported configurations: 2, 4 or 8 ports.
// One globally outstanding accepted request. Each L1: 4 sets, 2 or 4 words/line.
module mesi_multi #(parameter integer PORTS=2, BUS_CYCLES=3, LINE_WORDS=2)(
 input wire clk, rst,
 input wire [PORTS-1:0] req_valid, req_write,
 input wire [6*PORTS-1:0] req_addr,
 input wire [32*PORTS-1:0] req_data,
 output reg [PORTS-1:0] req_ready, resp_valid,
 output reg [32*PORTS-1:0] resp_data,
 output wire bus_busy,
 output reg ownership, invalidation, writeback, local_hit,
 output reg [31:0] invalidated_copies
);
 localparam [1:0] I=0,S=1,E=2,M=3, IDLE=0,EVICT=1,SNOOP=2;
 localparam integer LAT=BUS_CYCLES<1 ? 1 : BUS_CYCLES;
 // Keep invalid geometry elaboratable so parameter errors have a deliberate
 // time-zero diagnostic instead of a divide-by-zero or malformed part select.
 // Only the supported geometries below can reach a simulation clock edge.
 localparam integer GEOMETRY_WORDS=(LINE_WORDS==2 || LINE_WORDS==4) ? LINE_WORDS : 2;
 generate
  if ((PORTS!=2 && PORTS!=4 && PORTS!=8) || (LINE_WORDS!=2 && LINE_WORDS!=4)) begin : unsupported_configuration
   initial $fatal(1,"MESI_PARAMETER_CONTRACT: PORTS=%0d LINE_WORDS=%0d; PORTS must be 2, 4 or 8; LINE_WORDS must be 2 or 4",PORTS,LINE_WORDS);
  end
 endgenerate
 localparam integer OFFSET=$clog2(GEOMETRY_WORDS);
 localparam integer TAG_BITS=4-OFFSET;
 localparam integer LINE_BITS=32*GEOMETRY_WORDS;
 localparam integer MEM_LINES=64/GEOMETRY_WORDS;
 reg [1:0] state [0:PORTS-1][0:3];
 reg [TAG_BITS-1:0] tags [0:PORTS-1][0:3];
 reg [LINE_BITS-1:0] cache [0:PORTS-1][0:3], mem [0:MEM_LINES-1];
 reg [1:0] phase;
 integer turn,owner,left;
 reg wr;
 reg [5:0] addr;
 reg [31:0] value;
 integer selected, scan, candidate;
 always @* begin
  selected=-1; req_ready=0;
  if(!rst && phase==IDLE)
   for(scan=0;scan<PORTS;scan=scan+1) begin
    candidate=turn+scan;
    if(candidate>=PORTS) candidate=candidate-PORTS;
    if(selected<0 && req_valid[candidate]) begin
     selected=candidate; req_ready[candidate]=1;
    end
   end
 end
 wire [5:0] in_addr=selected>=0 ? req_addr[6*selected+:6] : 6'd0;
 wire [31:0] in_value=selected>=0 ? req_data[32*selected+:32] : 32'd0;
 wire [1:0] in_set=in_addr[OFFSET+:2], slot=addr[OFFSET+:2];
 wire [5-OFFSET:0] line=addr[5:OFFSET];
 wire hit=selected>=0 && state[selected][in_set]!=I && tags[selected][in_set]==in_addr[5:OFFSET+2];
 reg [PORTS-1:0] match_peer;
 reg [LINE_BITS-1:0] refill;
 reg dirty_peer;
 integer peer,peer_count;
 always @* begin
  match_peer=0; refill=mem[line]; dirty_peer=0; peer_count=0;
  for(peer=0;peer<PORTS;peer=peer+1)
   if(peer!=owner && state[peer][slot]!=I && tags[peer][slot]==addr[5:OFFSET+2]) begin
    match_peer[peer]=1;
    peer_count=peer_count+1;
    if(!dirty_peer) refill=cache[peer][slot];
    if(state[peer][slot]==M) dirty_peer=1;
   end
 end
 function automatic [LINE_BITS-1:0] store_word(input [LINE_BITS-1:0] d,input [OFFSET-1:0] w,input [31:0] v);
   begin
    store_word=d;
    store_word[32*w+:32]=v;
   end
 endfunction
 function automatic [31:0] load_word(input [LINE_BITS-1:0] d,input [OFFSET-1:0] w);
   load_word=d[32*w+:32];
 endfunction
 assign bus_busy=phase!=IDLE;
 integer c,s,j;
 always @(posedge clk) begin
  resp_valid<=0; ownership<=0; invalidation<=0; writeback<=0; local_hit<=0; invalidated_copies<=0;
  if(rst) begin
   phase<=IDLE; turn<=0; resp_data<=0; left<=0;
   owner<=0; wr<=0; addr<=0; value<=0;
   for(c=0;c<PORTS;c=c+1) for(s=0;s<4;s=s+1) begin
    state[c][s]<=I; tags[c][s]<=0; cache[c][s]<=0;
   end
   for(j=0;j<MEM_LINES;j=j+1) mem[j]<=0;
  end else if(phase==IDLE) begin
   if(selected>=0) begin
    turn<=selected==PORTS-1 ? 0 : selected+1;
    if(hit && (!req_write[selected] || state[selected][in_set]!=S)) begin
     if(req_write[selected]) begin
      cache[selected][in_set]<=store_word(cache[selected][in_set],in_addr[OFFSET-1:0],in_value);
      state[selected][in_set]<=M;
     end
     resp_valid[selected]<=1; local_hit<=1;
     resp_data[32*selected+:32]<=req_write[selected] ? in_value : load_word(cache[selected][in_set],in_addr[OFFSET-1:0]);
    end else begin
     owner<=selected; addr<=in_addr; wr<=req_write[selected]; value<=in_value; left<=LAT;
     phase<=(!hit && state[selected][in_set]==M) ? EVICT : SNOOP;
    end
   end
  end else if(left!=1) left<=left-1;
  else if(phase==EVICT) begin
   mem[{tags[owner][slot],slot}]<=cache[owner][slot];
   state[owner][slot]<=I; writeback<=1; left<=LAT; phase<=SNOOP;
  end else begin
   if(dirty_peer && !wr) begin mem[line]<=refill; writeback<=1; end
   for(c=0;c<PORTS;c=c+1)
    if(match_peer[c]) state[c][slot]<=wr ? I : S;
   cache[owner][slot]<=wr ? store_word(refill,addr[OFFSET-1:0],value) : refill;
   tags[owner][slot]<=addr[5:OFFSET+2];
   state[owner][slot]<=wr ? M : (peer_count==0 ? E : S);
   resp_data[32*owner+:32]<=wr ? value : load_word(refill,addr[OFFSET-1:0]);
   resp_valid[owner]<=1; ownership<=wr;
   invalidation<=wr && peer_count!=0;
   invalidated_copies<=wr ? peer_count : 0;
   phase<=IDLE;
  end
 end
endmodule
