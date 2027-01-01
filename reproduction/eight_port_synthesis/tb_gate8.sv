`timescale 1ns/1ps
module tb_gate8 #(parameter integer PORTS=8,LINE_WORDS=2,BUS_CYCLES=1,SEED=1,ACTIVE_CYCLES=1000,DRAIN_CYCLES=120,REQUIRE_COVERAGE=1);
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
 reg [31:0] rng=SEED;
 function automatic [31:0] next_rng(input [31:0] x);
  reg [31:0] t;
  begin t=x^(x<<13);t=t^(t>>17);next_rng=t^(t<<5);end
 endfunction
 reg [PORTS-1:0] accepted=0;
 reg owed=0,owed_write=0;
 integer owed_port=0;
 reg [5:0] owed_addr=0;
 reg [31:0] owed_data=0;
 integer c,p,i,grants=0,completions=0,cancels=0,wait_cancels=0,resets=0,checks=0;
 integer hits=0,writebacks=0,ownerships=0,invalids=0,max_copies=0;
 integer turn=0,chosen,j;
 reg [PORTS-1:0] expected_ready,completed_reads=0,completed_writes=0;
 initial begin
  for(i=0;i<64;i=i+1) gold[i]=0;
  @(posedge clk); #1; // first reset
  for(c=0;c<ACTIVE_CYCLES+DRAIN_CYCLES;c=c+1) begin
   @(negedge clk);
   rst=(c==197 || c==399 || c==607 || c==809);
   for(p=0;p<PORTS;p=p+1) begin
    if(rst && req_valid[p] && !accepted[p]) wait_cancels=wait_cancels+1;
    if(rst || accepted[p]) req_valid[p]=0;
    if(!rst && c<ACTIVE_CYCLES && !req_valid[p]) begin
     rng=next_rng(rng);
     if(rng[1:0]!=0) begin
      req_valid[p]=1;
      req_write[p]=rng[2] || rng[3];
      case(rng[6:4])
       0,1: req_addr[6*p+:6]=rng[9:8] & (LINE_WORDS-1);
       2,3: req_addr[6*p+:6]=4*LINE_WORDS+(rng[9:8] & (LINE_WORDS-1));
       default: req_addr[6*p+:6]=rng[15:10];
      endcase
      rng=next_rng(rng);req_data[32*p+:32]=rng;
     end
    end
   end
   @(posedge clk);
   if(ar !== br) $fatal(1,"GATE_READY_MISMATCH cycle=%0d",c);
   if((^ar)===1'bx || (ar & ~req_valid)!=0 || (ar & (ar-1'b1))!=0) $fatal(1,"RTL_GRANT_INVALID");
   expected_ready=0;chosen=-1;
   if(!rst && !owed) begin
    for(j=0;j<PORTS;j=j+1) if(chosen<0 && req_valid[(turn+j)%PORTS]) chosen=(turn+j)%PORTS;
    if(chosen>=0) expected_ready[chosen]=1;
   end
   if(ar!==expected_ready) $fatal(1,"ORACLE_ROUND_ROBIN cycle=%0d",c);
   accepted=ar;
   if(rst) begin
    if(owed) cancels=cancels+1;
    owed=0;turn=0;resets=resets+1;
    for(i=0;i<64;i=i+1) gold[i]=0;
   end else if(|accepted) begin
    if(owed) $fatal(1,"OVERLAPPED_ACCEPT");
    owed=1;grants=grants+1;
    for(p=0;p<PORTS;p=p+1) if(accepted[p]) begin
     turn=(p+1)%PORTS;owed_port=p;owed_write=req_write[p];owed_addr=req_addr[6*p+:6];owed_data=req_data[32*p+:32];
    end
   end
   #1;
   if({ar,az,ad,ab,ao,ai,aw,ah,ac} !== {br,bz,bd,bb,bo,bi,bw,bh,bc})
    $fatal(1,"GATE_OUTPUT_MISMATCH cycle=%0d",c);
   if((^az)===1'bx) $fatal(1,"UNKNOWN_RESPONSE");
   if(|az) begin
    if(!owed || az !== ({{(PORTS-1){1'b0}},1'b1}<<owed_port)) $fatal(1,"ORACLE_RESPONSE_OWNER");
    if(owed_write) gold[owed_addr]=owed_data;
    if(ad[32*owed_port+:32] !== gold[owed_addr]) $fatal(1,"ORACLE_DATA cycle=%0d addr=%0d",c,owed_addr);
    if(owed_write) completed_writes[owed_port]=1; else completed_reads[owed_port]=1;
    owed=0;completions=completions+1;
   end
   if(ab !== owed) $fatal(1,"ORACLE_BUSY");
   if(ah) hits=hits+1;
   if(aw) writebacks=writebacks+1;
   if(ao) ownerships=ownerships+1;
   if(ai) invalids=invalids+1;
   if(ac>max_copies) max_copies=ac;
   checks=checks+1;
  end
  if(owed || req_valid!=0 || grants!=completions+cancels) $fatal(1,"ORACLE_CONSERVATION");
  if(REQUIRE_COVERAGE && (hits==0 || writebacks==0 || ownerships==0 || invalids==0)) $fatal(1,"INSUFFICIENT_EVENT_COVERAGE");
  if(completed_reads!=={PORTS{1'b1}} || completed_writes!=={PORTS{1'b1}}) $fatal(1,"INCOMPLETE_EIGHT_PORT_COVERAGE");
  $display("PASS ports=%0d words=%0d latency=%0d seed=%0d cycles=%0d grants=%0d completions=%0d reset_cancels=%0d waiting_cancels=%0d resets=%0d hits=%0d writebacks=%0d ownerships=%0d invalidations=%0d max_copies=%0d read_mask=%h write_mask=%h",PORTS,LINE_WORDS,BUS_CYCLES,SEED,checks,grants,completions,cancels,wait_cancels,resets,hits,writebacks,ownerships,invalids,max_copies,completed_reads,completed_writes);
  $finish;
 end
endmodule
