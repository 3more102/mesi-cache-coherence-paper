`timescale 1ns/1ps
module tb_native;
 localparam PORTS=4, LINE_WORDS=4;
 reg clk=0,rst=1;
 always #5 clk=~clk;
 reg [PORTS-1:0] req_valid=0,req_write=0;
 reg [6*PORTS-1:0] req_addr={6'd12,6'd8,6'd4,6'd0};
 reg [32*PORTS-1:0] req_data=0;
 wire [PORTS-1:0] req_ready,resp_valid;
 wire [32*PORTS-1:0] resp_data;
 wire bus_busy,ownership,invalidation,writeback,local_hit;
 wire [31:0] invalidated_copies;
 mesi_multi #(.PORTS(PORTS),.LINE_WORDS(LINE_WORDS),.BUS_CYCLES(1)) dut(.*);
 reg [PORTS-1:0] pending=0,accepted;
 integer grant_wait[0:PORTS-1], served[0:PORTS-1];
 integer cycles,p,total=0;
 initial begin
  for(p=0;p<PORTS;p=p+1) begin grant_wait[p]=0;served[p]=0;end
  @(negedge clk);rst=0;req_valid=4'b1111;
  for(cycles=0;cycles<40;cycles=cycles+1) begin
   @(posedge clk);accepted=req_ready;
   #1;
   if((resp_valid & ~(pending|accepted)) != 0)
    $fatal(1,"NATIVE_WRONG_RESPONSE");
   pending=(pending|accepted)&~resp_valid;
   if(bus_busy !== (|pending)) $fatal(1,"NATIVE_BUSY_CONSERVATION");
   for(p=0;p<PORTS;p=p+1) begin
    if(resp_valid[p]) begin served[p]=served[p]+1;total=total+1;end
    if(accepted[p]) grant_wait[p]=0;
    else if(|accepted) grant_wait[p]=grant_wait[p]+1;
    if(grant_wait[p]>PORTS-1) $fatal(1,"NATIVE_GRANT_FAIRNESS");
   end
  end
  for(p=0;p<PORTS;p=p+1) if(served[p]==0) $fatal(1,"NATIVE_NO_SERVICE");
  $display("NATIVE_PASS cycles=%0d completions=%0d",cycles,total);
  $finish;
 end
endmodule
