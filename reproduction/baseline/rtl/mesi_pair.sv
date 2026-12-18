`timescale 1ns/1ps
// Two blocking request ports; 6-bit word addresses; 4 sets, 2 words/line.
// Centralized arbiter/snoop datapath. One globally outstanding transaction.
module mesi_pair #(parameter integer BUS_CYCLES=3)(
 input wire clk, rst,
 input wire [1:0] req_valid, req_write,
 input wire [11:0] req_addr,
 input wire [63:0] req_data,
 output reg [1:0] req_ready, resp_valid,
 output reg [63:0] resp_data,
 output wire bus_busy,
 output reg ownership, invalidation, writeback, local_hit
);
 localparam [1:0] I=0,S=1,E=2,M=3;
 localparam [1:0] IDLE=0,EVICT=1,SNOOP=2;
 reg [1:0] state [0:1][0:3];
 reg [2:0] tags [0:1][0:3];
 reg [63:0] cache [0:1][0:3], mem [0:31];
 reg [1:0] phase;
 reg turn, owner, wr;
 reg [5:0] addr;
 reg [31:0] value;
 integer left;
 wire sel = req_valid[0] && req_valid[1] ? turn : req_valid[1];
 wire [5:0] in_addr = sel ? req_addr[11:6] : req_addr[5:0];
 wire [31:0] in_value = sel ? req_data[63:32] : req_data[31:0];
 wire [1:0] in_set=in_addr[2:1], slot=addr[2:1];
 wire hit=state[sel][in_set]!=I && tags[sel][in_set]==in_addr[5:3];
 wire peer_hit=state[!owner][slot]!=I && tags[!owner][slot]==addr[5:3];
 wire [4:0] line=addr[5:1];
 wire [63:0] refill=peer_hit ? cache[!owner][slot] : mem[line];
 function automatic [63:0] store_word(input [63:0] data,input wordsel,input [31:0] v);
  store_word=wordsel ? {v,data[31:0]} : {data[63:32],v};
 endfunction
 function automatic [31:0] load_word(input [63:0] data,input wordsel);
  load_word=wordsel ? data[63:32] : data[31:0];
 endfunction
 localparam integer LAT = BUS_CYCLES<1 ? 1 : BUS_CYCLES;
 assign bus_busy=phase!=IDLE;
 always @* begin
  req_ready=0;
  if (!rst && phase==IDLE && (|req_valid)) req_ready[sel]=1;
 end
 integer c,s,j;
 always @(posedge clk) begin
  resp_valid<=0; ownership<=0; invalidation<=0; writeback<=0; local_hit<=0;
  if(rst) begin
   phase<=IDLE; turn<=0; resp_data<=0; left<=0;
   owner<=0; wr<=0; addr<=0; value<=0;
   for(c=0;c<2;c=c+1) for(s=0;s<4;s=s+1) begin
    state[c][s]<=I; tags[c][s]<=0; cache[c][s]<=0;
   end
   for(j=0;j<32;j=j+1) mem[j]<=0;
  end else if(phase==IDLE) begin
   if(|(req_valid & req_ready)) begin
    turn<=!sel;
    if(hit && (!req_write[sel] || state[sel][in_set]!=S)) begin
     if(req_write[sel]) begin
      cache[sel][in_set]<=store_word(cache[sel][in_set],in_addr[0],in_value);
      state[sel][in_set]<=M;
     end
     resp_valid[sel]<=1; local_hit<=1;
     resp_data[32*sel +: 32]<=req_write[sel] ? in_value : load_word(cache[sel][in_set],in_addr[0]);
    end else begin
     owner<=sel; addr<=in_addr; wr<=req_write[sel]; value<=in_value; left<=LAT;
     if(!hit && state[sel][in_set]==M) phase<=EVICT;
     else phase<=SNOOP;
    end
   end
  end else if(left!=1) left<=left-1;
  else if(phase==EVICT) begin
   mem[{tags[owner][slot],slot}]<=cache[owner][slot];
   state[owner][slot]<=I; writeback<=1; left<=LAT; phase<=SNOOP;
  end else begin
   if(peer_hit && state[!owner][slot]==M && !wr) begin
    mem[line]<=refill; writeback<=1;
   end
   if(peer_hit) begin
    state[!owner][slot]<=wr ? I : S;
    invalidation<=wr;
   end
   tags[owner][slot]<=addr[5:3];
   state[owner][slot]<=wr ? M : peer_hit ? S : E;
   cache[owner][slot]<=wr ? store_word(refill,addr[0],value) : refill;
   resp_data[32*owner +: 32]<=wr ? value : load_word(refill,addr[0]);
   resp_valid[owner]<=1; ownership<=wr; phase<=IDLE;
  end
 end
endmodule
