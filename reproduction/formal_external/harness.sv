// Independent monitor: only the public interface is observed.
module formal_external #(
 parameter integer PORTS=2, LINE_WORDS=2, BUS_CYCLES=1
)(input wire clk,rst,
  input wire [PORTS-1:0] req_valid,req_write,
  input wire [6*PORTS-1:0] req_addr,
  input wire [32*PORTS-1:0] req_data);
 wire [PORTS-1:0] req_ready,resp_valid;
 wire [32*PORTS-1:0] resp_data;
 wire bus_busy,ownership,invalidation,writeback,local_hit;
 wire [31:0] invalidated_copies;
 mesi_multi #(.PORTS(PORTS),.LINE_WORDS(LINE_WORDS),.BUS_CYCLES(BUS_CYCLES)) dut(.*);
 localparam integer LAT=BUS_CYCLES<1 ? 1 : BUS_CYCLES;
 // One accepted request can be pending. The outputs visible at an edge are
 // the result of the previous edge, tracked independently by accepted_prev.
 reg started=0;
 reg [PORTS-1:0] owed=0,accepted_prev=0;
 wire [PORTS-1:0] available=owed|accepted_prev;
 wire [PORTS-1:0] remaining=available&~resp_valid;
 localparam integer WAIT_MAX=(PORTS-1)*(2*LAT+1)+2*LAT;
 localparam integer WAIT_W=$clog2(WAIT_MAX+2);
 reg [$clog2(PORTS+1)-1:0] grants_waited [0:PORTS-1];
 reg [WAIT_W-1:0] cycles_waited [0:PORTS-1];
 integer p;
 always @(posedge clk) begin
  if(!started) assume(rst);
  started<=1;
  if(started) begin
   assert((req_ready & ~req_valid)==0);
   assert((req_ready & (req_ready-1'b1))==0);
   assert((resp_valid & (resp_valid-1'b1))==0);
   assert((resp_valid & ~available)==0);
   assert((available & (available-1'b1))==0);
   assert(bus_busy==(|remaining));
   assert((|req_ready)==(!rst && !bus_busy && |req_valid));
   assert(!(ownership || invalidation || local_hit) || |resp_valid);
   assert(!invalidation || ownership);
   assert((|invalidated_copies)==invalidation);
   assert(invalidated_copies<=PORTS-1);
   for(p=0;p<PORTS;p=p+1) begin
    assert(grants_waited[p]<=PORTS-1);
    assert(cycles_waited[p]<=WAIT_MAX);
   end
  end
  if(rst) begin
   owed<=0; accepted_prev<=0;
   for(p=0;p<PORTS;p=p+1) begin
    grants_waited[p]<=0; cycles_waited[p]<=0;
   end
  end else begin
   owed<=remaining; accepted_prev<=req_ready;
   for(p=0;p<PORTS;p=p+1) begin
    if(!req_valid[p] || req_ready[p]) begin
     grants_waited[p]<=0; cycles_waited[p]<=0;
    end else begin
     cycles_waited[p]<=cycles_waited[p]+1'b1;
     if(|req_ready) grants_waited[p]<=grants_waited[p]+1'b1;
    end
   end
  end
 end
endmodule
