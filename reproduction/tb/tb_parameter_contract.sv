`timescale 1ns/1ps
module parameter_contract #(
 parameter integer PORTS=2, LINE_WORDS=2, BUS_CYCLES=3
);
 reg clk=0,rst=1;
 always #5 clk=~clk;
 reg [PORTS-1:0] req_valid=0, req_write=0;
 reg [6*PORTS-1:0] req_addr=0;
 reg [32*PORTS-1:0] req_data=0;
 wire [PORTS-1:0] req_ready,resp_valid;
 wire [32*PORTS-1:0] resp_data;
 wire bus_busy,ownership,invalidation,writeback,local_hit;
 wire [31:0] invalidated_copies;
 mesi_multi #(.PORTS(PORTS),.LINE_WORDS(LINE_WORDS),.BUS_CYCLES(BUS_CYCLES)) dut(.*);
 integer latency;
 initial begin
  @(negedge clk); rst=0; req_valid[0]=1; req_addr[0+:6]=6'd3;
  #1;
  if(req_ready[0] !== 1'b1) $fatal(1,"request not ready");
  @(posedge clk); #1; req_valid=0; latency=0;
  while(resp_valid[0] !== 1'b1 && latency<20) begin
   @(posedge clk); #1; latency=latency+1;
  end
  if(resp_valid[0] !== 1'b1) $fatal(1,"no response");
  $display("RESPONSE ports=%0d words=%0d bus=%0d cycles=%0d data=%h",PORTS,LINE_WORDS,BUS_CYCLES,latency,resp_data[0+:32]);
  if(PORTS!=2 && PORTS!=4 && PORTS!=8 || LINE_WORDS!=2 && LINE_WORDS!=4)
   $fatal(1,"unsupported configuration reached response");
  if(resp_data[0+:32] !== 32'd0 || latency!=(BUS_CYCLES<1?1:BUS_CYCLES))
   $fatal(1,"incorrect supported read");
  $finish;
 end
endmodule
