`timescale 1ns/1ps
module check #(parameter BUS_CYCLES=3, LINE_WORDS=2);
reg clk=0,rst=1; always #5 clk=~clk;
reg [3:0] req=0, wr=0;
reg [23:0] addr=0; reg [127:0] data=0;
wire [3:0] ready,valid; wire [127:0] resp;
wire busy,own,inv,wb,local_hit;
wire [31:0] copies;
mesi_multi #(.PORTS(4),.BUS_CYCLES(BUS_CYCLES),.LINE_WORDS(LINE_WORDS)) dut(clk,rst,req,wr,addr,data,ready,valid,resp,busy,own,inv,wb,local_hit,copies);
reg [31:0] model [0:63];
integer operations=0;
task send(input integer p,input bit w,input [5:0] a,input [31:0] v,input integer expect_inv);
 begin
  @(negedge clk);
  req[p]=1;wr[p]=w;addr[6*p+:6]=a;data[32*p+:32]=v;
  @(posedge clk); if (ready!==(4'b1<<p)) $fatal(1,"handshake p=%d ready=%h",p,ready);
  #1 req=0;
  while(valid===0) begin @(posedge clk); #1; end
  if (valid!==(4'b1<<p)) $fatal(1,"response port p=%d valid=%h",p,valid);
  if (w) model[a]=v;
  if (resp[32*p+:32]!==model[a]) $fatal(1,"stale/readback p=%d a=%d got=%h want=%h",p,a,resp[32*p+:32],model[a]);
  if(expect_inv>=0 && (copies!==expect_inv || inv!==(expect_inv!=0))) $fatal(1,"invalidation p=%d got=%d expect=%d",p,copies,expect_inv);
  operations++;
 end
endtask
task wrap_check;
 integer j,p;reg [3:0] rp, accepted;
 begin
  @(negedge clk);
  req=15;wr=0;addr={6'd9,6'd6,6'd3,6'd0};
  for(j=0;j<4;j++) begin
   p=(j+2)%4; // previous serial request was interface 1
   @(posedge clk);
   while(ready===0) @(posedge clk);
   accepted = ready & req;
   if (accepted!==(4'b1<<p)) $fatal(1,"arbiter wrap grant %d got %h",p,accepted);
   #1 req=req & ~accepted;
   while(valid===0) begin @(posedge clk); #1; end
   rp=valid;
   if(rp!==accepted || resp[32*p+:32]!==model[addr[6*p+:6]]) $fatal(1,"arbiter wrap response %d",p);
   operations++;
  end
 end
endtask
integer i; reg [31:0] x=32'h9e3779b9;
initial begin
 for(i=0;i<64;i++) model[i]=0;
 repeat(3) @(negedge clk); rst=0;
 for(i=0;i<4;i++) send(i,0,0,0,0);
 send(3,1,0,32'hcafeabcd,3);
 send(0,1,1,32'hdeadbeef,1);
 send(1,0,0,0,0);
 send(2,0,1,0,0);
 send(1,0,1,0,0);
 wrap_check();
 for(i=0;i<1200;i++) begin
  x=x^(x<<13);x=x^(x>>17);x=x^(x<<5);send(x[1:0],x[8],x[7:2],x,-1);
 end
 for(i=0;i<64;i++) begin
  send(0,0,i,0,-1);send(3,0,i,0,-1);
 end
 $display("PASS latency=%d operations=%d",BUS_CYCLES,operations);
 $finish;
end
initial begin #2000000; $fatal(1,"timeout"); end
endmodule
