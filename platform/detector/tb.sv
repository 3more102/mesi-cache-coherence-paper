module test;
 reg clk=0,rst=1,valid=1,store=1,ownership=1;
 reg [1:0] line=0,word_idx=0,writer=0;
 reg [7:0] victims=1, waited=2, traffic=3;
 wire [3:0] split,modified;
 wire [1:0] last_writer,confidence;
 wire [7:0] accesses,transfers,invalidations,wait_sum,bus_ops;
 sharing_monitor #(.WORDS(4),.PORTS(4)) dut(.*);
 task tick(input integer p,w,score);
  begin
   writer=p; word_idx=w;
   #1 clk=1; #1 clk=0;
   if(confidence!==score) $fatal(1,"confidence");
  end
 endtask
 initial begin
  tick(0,0,0); rst=0;
  tick(0,0,0); tick(0,3,0);
  if(modified!==9) $fatal(1,"writer mask");
  tick(1,0,0); tick(2,1,1); tick(3,1,0);
  waited=0; tick(0,2,0); waited=2;
  tick(1,3,1); tick(2,2,2);
  if(split!==0) $fatal(1,"early");
  tick(3,3,3);
  if(split!==1 || transfers!==7 || accesses!==9 || invalidations!==9 ||
     wait_sum!==16 || bus_ops!==27 || last_writer!==3) $fatal(1,"statistics");
  line=2; tick(3,2,0);
  valid=0; tick(0,0,0); valid=1;
  if(transfers!==0 || accesses!==1) $fatal(1,"alias");
  ownership=0; tick(0,1,0); ownership=1;
  if(transfers!==0 || modified!==2) $fatal(1,"no ownership");
  line=0; store=0;
  repeat(260) tick(0,0,3);
  if(bus_ops!==255 || accesses!==255 || modified!==8) $fatal(1,"saturation");
  tick(0,1,3); store=1; tick(0,3,2);
  if(split!==1) $fatal(1,"lost split");
  rst=1; tick(0,0,0);
  if(split!==0 || modified!==0 || wait_sum!==0) $fatal(1,"reset");
  $display("PASS monitor");
 end
endmodule
