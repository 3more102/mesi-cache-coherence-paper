`timescale 1ns/1ps
module tb_directed #(parameter integer PORTS=2,LINE_WORDS=2,BUS_CYCLES=1);
 reg clk=0,rst=1;
 always #5 clk=~clk;
 reg [PORTS-1:0] req_valid=0,req_write=0;
 reg [6*PORTS-1:0] req_addr=0;
 reg [32*PORTS-1:0] req_data=0;
 wire [PORTS-1:0] ar,az,br,bz;
 wire [32*PORTS-1:0] ad,bd;
 wire ab,ao,ai,aw,ah,bb,bo,bi,bw,bh;
 wire [31:0] ac,bc;
 mesi_multi #(.PORTS(PORTS),.LINE_WORDS(LINE_WORDS),.BUS_CYCLES(BUS_CYCLES)) rtl(
 .clk(clk),.rst(rst),.req_valid(req_valid),.req_write(req_write),.req_addr(req_addr),.req_data(req_data),
 .req_ready(ar),.resp_valid(az),.resp_data(ad),.bus_busy(ab),.ownership(ao),.invalidation(ai),.writeback(aw),.local_hit(ah),.invalidated_copies(ac));
 mesi_gate gate(.clk(clk),.rst(rst),.req_valid(req_valid),.req_write(req_write),.req_addr(req_addr),.req_data(req_data),
 .req_ready(br),.resp_valid(bz),.resp_data(bd),.bus_busy(bb),.ownership(bo),.invalidation(bi),.writeback(bw),.local_hit(bh),.invalidated_copies(bc));
 reg [31:0] gold[0:63];

 reg [PORTS-1:0] accepted=0;
 reg owed=0,owed_write=0;
 integer owed_port=0;
 reg [5:0] owed_addr=0;
 reg [31:0] owed_data=0;
 integer p,i,c=0,grants=0,completions=0,cancels=0;
 integer hits=0,writebacks=0,ownerships=0,invalids=0;
 task automatic tick;
  begin
   @(posedge clk);
   if(ar !== br) $fatal(1,"GATE_READY_MISMATCH");
   if((^ar)===1'bx || (ar & ~req_valid)!=0 || (ar & (ar-1'b1))!=0) $fatal(1,"RTL_GRANT_INVALID");
   accepted=ar;
   if(rst) begin
    if(owed) cancels=cancels+1;
    owed=0;
    for(i=0;i<64;i=i+1) gold[i]=0;
   end else if(|accepted) begin
    if(owed) $fatal(1,"OVERLAPPED_ACCEPT");
    owed=1;grants=grants+1;
    for(p=0;p<PORTS;p=p+1) if(accepted[p]) begin
     owed_port=p;owed_write=req_write[p];owed_addr=req_addr[6*p+:6];owed_data=req_data[32*p+:32];
    end
   end
   #1;
   if({ar,az,ad,ab,ao,ai,aw,ah,ac} !== {br,bz,bd,bb,bo,bi,bw,bh,bc}) $fatal(1,"GATE_OUTPUT_MISMATCH cycle=%0d",c);
   if((^az)===1'bx) $fatal(1,"UNKNOWN_RESPONSE");
   if(|az) begin
    if(!owed || az !== ({{(PORTS-1){1'b0}},1'b1}<<owed_port)) $fatal(1,"ORACLE_RESPONSE_OWNER");
    if(owed_write) gold[owed_addr]=owed_data;
    if(ad[32*owed_port+:32] !== gold[owed_addr]) $fatal(1,"ORACLE_DATA cycle=%0d addr=%0d",c,owed_addr);
    owed=0;completions=completions+1;
   end
   if(ab !== owed) $fatal(1,"ORACLE_BUSY");
   if(ah) hits=hits+1;
   if(aw) writebacks=writebacks+1;
   if(ao) ownerships=ownerships+1;
   if(ai) invalids=invalids+1;
   c=c+1;
  end
 endtask
 task automatic issue(input integer port,input bit wr,input [5:0] addr,input [31:0] value,input bit cancel);
  integer n;
  begin
   @(negedge clk);
   req_valid=1<<port;req_write=wr<<port;req_addr[6*port+:6]=addr;req_data[32*port+:32]=value;
   tick; n=0;
   while(!accepted[port] && n<20) begin tick;n=n+1;end
   if(!accepted[port]) $fatal(1,"DIRECTED_NO_GRANT");
   @(negedge clk);req_valid=0;
   if(cancel) begin
    if(!owed) $fatal(1,"DIRECTED_NOT_BUSY_FOR_RESET");
    rst=1;tick;@(negedge clk);rst=0;
   end else begin
    n=0;
    while(owed && n<20) begin tick;n=n+1;end
    if(owed) $fatal(1,"DIRECTED_TIMEOUT");
   end
  end
 endtask
 initial begin
  @(posedge clk);#1; // establish known reset state before comparison
  for(i=0;i<64;i=i+1) gold[i]=0;
  @(negedge clk);rst=0;
  issue(0,1,0,32'hA58F01DE,0);
  issue(0,0,0,0,0);                    // local hit
  issue(1,0,0,0,0);                    // dirty peer read
  issue(1,1,1,32'hDD3329E7,0);         // shared upgrade
  issue(0,0,1,0,0);
  issue(0,1,0,32'hBB77AA19,0);
  issue(0,1,4*LINE_WORDS,32'h01234567,0); // dirty conflict
  issue(1,0,0,0,0);issue(1,0,1,0,0);
  if(PORTS==4) begin issue(2,0,0,0,0);issue(3,0,1,0,0);end
  issue(1,0,4*LINE_WORDS,0,0);
  issue(0,1,63,32'hCAFEABCD,1);        // reset a newly accepted busy miss
  issue(1,0,0,0,0);                    // reset memory
  if(owed || grants!=completions+cancels || cancels!=1) $fatal(1,"ORACLE_CONSERVATION");
  if(hits==0 || writebacks==0 || ownerships==0 || invalids==0) $fatal(1,"INSUFFICIENT_EVENT_COVERAGE");
  $display("PASS ports=%0d words=%0d latency=%0d cycles=%0d grants=%0d completions=%0d reset_cancels=%0d hits=%0d writebacks=%0d ownerships=%0d invalidations=%0d",PORTS,LINE_WORDS,BUS_CYCLES,c,grants,completions,cancels,hits,writebacks,ownerships,invalids);
  $finish;
 end
endmodule
