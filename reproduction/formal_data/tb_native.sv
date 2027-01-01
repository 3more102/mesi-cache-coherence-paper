`timescale 1ns/1ps
module tb_data;
 localparam PORTS=4, LINE_WORDS=4;
 reg clk=0,rst=1;
 always #5 clk=~clk;
 reg [PORTS-1:0] req_valid=0,req_write=0;
 reg [6*PORTS-1:0] req_addr=0;
 reg [32*PORTS-1:0] req_data=0;
 wire [PORTS-1:0] req_ready,resp_valid;
 wire [32*PORTS-1:0] resp_data;
 wire bus_busy,ownership,invalidation,writeback,local_hit;
 wire [31:0] invalidated_copies;
 mesi_multi #(.PORTS(PORTS),.LINE_WORDS(LINE_WORDS),.BUS_CYCLES(1)) dut(.*);
 reg [31:0] golden[0:63];
 integer i,total=0;
 task automatic request(input integer p,input bit wr,input [5:0] addr,input [31:0] value);
  integer n;
  begin
   @(negedge clk);
   req_valid=1<<p;req_write=wr<<p;req_addr[6*p+:6]=addr;req_data[32*p+:32]=value;
   @(posedge clk); n=0;
   while(req_ready[p] !== 1'b1 && n<20) begin @(posedge clk); n=n+1; end
   if(req_ready[p] !== 1'b1) $fatal(1,"NATIVE_NO_GRANT");
   #1;req_valid=0;
   n=0;
   while(resp_valid[p] !== 1'b1 && n<20) begin @(posedge clk);#1;n=n+1;end
   if(resp_valid !== (4'b1<<p)) $fatal(1,"NATIVE_NO_RESPONSE");
   if(wr) golden[addr]=value;
   if(resp_data[32*p+:32] !== golden[addr]) $fatal(1,"NATIVE_BAD_DATA port=%0d addr=%0d expected=%h observed=%h",p,addr,golden[addr],resp_data[32*p+:32]);
   total=total+1;
  end
 endtask
 initial begin
  for(i=0;i<64;i=i+1) golden[i]=0;
  @(negedge clk);rst=0;
  request(0,1,0,32'hA58F01DE); // M owner; dirty forwarding to distinct port
  request(1,0,0,0);
  request(1,1,1,32'hDD3329E7); // shared upgrade
  request(2,0,0,0);request(2,0,1,0); // independent words
  request(0,1,0,32'hBB77AA19);
  request(0,1,16,32'h01234567); // conflict: dirty eviction of line zero
  request(3,0,0,0);request(3,0,1,0);
  request(2,0,16,0);
  request(1,0,0,0);
  $display("NATIVE_PASS operations=%0d",total);$finish;
 end
endmodule
