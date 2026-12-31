// Exercise both word offsets and two distinct tags sharing set zero.
module harness(input wire clk, rst, input wire [1:0] valid, wr,
               input wire [3:0] choose, input wire [1:0] data);
 wire [5:0] a0 = {2'b0,choose[1],2'b0,choose[0]};
 wire [5:0] a1 = {2'b0,choose[3],2'b0,choose[2]};
 mesi_multi #(.BUS_CYCLES(1)) dut (
   .clk(clk),.rst(rst),.req_valid(valid),.req_write(wr),
   .req_addr({a1,a0}),.req_data({{32{data[1]}},{32{data[0]}}}));
endmodule
