// Four data patterns per writer, all word addresses unconstrained.
module formal_data #(parameter integer PORTS=2, LINE_WORDS=2, BUS_CYCLES=1)(
 input wire clk,rst,
 input wire [PORTS-1:0] req_valid,req_write,
 input wire [6*PORTS-1:0] req_addr,
 input wire [2*PORTS-1:0] pattern
);
 wire [32*PORTS-1:0] req_data;
 genvar i;
 generate for(i=0;i<PORTS;i=i+1) begin : expand
  assign req_data[32*i+:32]={16{pattern[2*i+:2]}};
 end endgenerate
 wire [PORTS-1:0] req_ready,resp_valid;
 wire [32*PORTS-1:0] resp_data;
 wire bus_busy,ownership,invalidation,writeback,local_hit;
 wire [31:0] invalidated_copies;
 mesi_multi #(.PORTS(PORTS),.LINE_WORDS(LINE_WORDS),.BUS_CYCLES(BUS_CYCLES)) dut(.*);
endmodule
