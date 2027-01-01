`timescale 1ns/1ps
// Raw cycle observations only. Independent analysis is performed by Python.
module cycle_ledger #(
 parameter integer PORTS=4,LINE_WORDS=4,BUS_CYCLES=3,
 parameter integer BURSTS=32,RANDOM_CYCLES=5000,SEED=1
);
 reg clk=0,rst=1; always #5 clk=~clk;
 reg[PORTS-1:0] req=0,wr=0;
 reg[6*PORTS-1:0] addr=0;
 reg[32*PORTS-1:0] data=0;
 wire[PORTS-1:0] ready,valid;
 wire[32*PORTS-1:0] response;
 wire busy,own,inv,wb,hit;
 wire[31:0] copies;
 mesi_multi #(.PORTS(PORTS),.LINE_WORDS(LINE_WORDS),.BUS_CYCLES(BUS_CYCLES))
 dut(clk,rst,req,wr,addr,data,ready,valid,response,busy,own,inv,wb,hit,copies);
 integer cycle=0,phase_id=0,fd;
 string tracefile;
 reg[PORTS-1:0] accepted=0,outstanding=0;
 reg[PORTS-1:0] observed_req,observed_ready,observed_wr;
 reg[6*PORTS-1:0] observed_addr;
 reg[32*PORTS-1:0] observed_data;
 reg observed_busy,observed_reset;
 integer issued[0:PORTS-1];
 integer j,p,all_issued,next_reset,reset_left,reset_count=0;
 reg[31:0] random_word;
 integer word_address;

 always @(posedge clk) begin
  cycle++;
  observed_req=req;observed_ready=ready;observed_wr=wr;
  observed_addr=addr;observed_data=data;observed_busy=busy;observed_reset=rst;
  accepted=rst ? 0 : req&ready;
  #1;
  if(rst) outstanding=0;
  else outstanding=(outstanding|accepted)&~valid;
  // First synchronous reset edge establishes known state: omit pre-edge
  // uninitialized observations, begin with the subsequent reset edge.
  if(cycle>1) $fdisplay(fd,"%0d,%0d,%0d,%h,%h,%h,%h,%h,%0d,%h,%h,%0d,%0d,%0d,%0d,%0d,%0d",
    cycle,phase_id,observed_reset,observed_req,observed_wr,observed_addr,
    observed_data,observed_ready,observed_busy,valid,response,busy,own,inv,wb,hit,copies);
 end

 function automatic [31:0] next_random(input [31:0] v);
  reg[31:0] x;
  begin x=v^(v<<13);x=x^(x>>17);x=x^(x<<5);next_random=x;end
 endfunction

 task automatic drain;
  begin
   while(req!=0 || outstanding!=0) begin
    @(negedge clk);req=req&~accepted;
   end
  end
 endtask

 initial begin
  if(!$value$plusargs("trace=%s",tracefile)) $fatal(1,"trace path missing");
  fd=$fopen(tracefile,"w");
  if(fd==0) $fatal(1,"cannot create trace");
  $fdisplay(fd,"cycle,phase,reset,req,wr,addr,data,ready,prebusy,valid,response,postbusy,ownership,invalidation,writeback,local_hit,copies");
  random_word=32'h9e3779b9 ^ SEED;
  repeat(3) @(negedge clk);rst=0;
  // Warm one private dirty line per port. Distinct line IDs prevent inter-port
  // sharing, even when separate L1s use matching set indices. Round robin turn returns to zero after the warm-up batch.
  for(p=0;p<PORTS;p++) begin
   req[p]=1;wr[p]=1;addr[6*p+:6]=p*LINE_WORDS;data[32*p+:32]=32'hA1000000+p;
  end
  drain();
  // Sustained dirty conflict stores: alternate tag, keep private set.
  // All ports have a pending offer whenever not holding an accepted request.
  phase_id=1;
  for(p=0;p<PORTS;p++) issued[p]=0;
  all_issued=0;
  while(!all_issued || req!=0 || outstanding!=0) begin
   for(p=0;p<PORTS;p++) if(!req[p] && !outstanding[p] && issued[p]<BURSTS) begin
    issued[p]++;
    req[p]=1;wr[p]=1;
    addr[6*p+:6]=(p+((PORTS>4)?PORTS:4)*(issued[p]%2))*LINE_WORDS;
    data[32*p+:32]=32'hC0000000+(p<<16)+issued[p];
   end
   @(negedge clk);req=req&~accepted;
   all_issued=1;
   for(p=0;p<PORTS;p++) if(issued[p]<BURSTS) all_issued=0;
  end
  // Long asymmetric traffic; reset only when there is an accepted outstanding
  // request and queued offers whenever possible, so cancellation is real.
  phase_id=2;next_reset=377;reset_left=0;
  for(j=0;j<RANDOM_CYCLES;j++) begin
   if(reset_left>0) begin
    rst=1;req=0;reset_left--;
   end else if(j>=next_reset && outstanding!=0 && req!=0) begin
    rst=1;req=0;reset_left=1;next_reset+=377;reset_count++;
   end else begin
    rst=0;
    for(p=0;p<PORTS;p++) if(!req[p] && !outstanding[p]) begin
     random_word=next_random(random_word);
     if(p==0 || (random_word & ((1<<p)-1))==0) begin
      req[p]=1;wr[p]=random_word[4];word_address=random_word[10:5];
      if(random_word[12:11]==0) word_address=word_address%LINE_WORDS;
      addr[6*p+:6]=word_address;
      random_word=next_random(random_word);data[32*p+:32]=random_word;
     end
    end
   end
   @(negedge clk);req=req&~accepted;
  end
  rst=0;phase_id=3;drain();
  // Complete address readback, every port. The accepted data oracle is external.
  phase_id=4;
  for(j=0;j<64;j++) for(p=0;p<PORTS;p++) begin
   req[p]=1;wr[p]=0;addr[6*p+:6]=j;data[32*p+:32]=0;drain();
  end
  if(reset_count<2) $fatal(1,"insufficient live reset coverage");
  $fclose(fd);
  $display("CAPTURE ports=%0d words=%0d latency=%0d bursts=%0d random_cycles=%0d seed=%0d cycles=%0d live_resets=%0d",
     PORTS,LINE_WORDS,BUS_CYCLES,BURSTS,RANDOM_CYCLES,SEED,cycle-1,reset_count);
  $finish;
 end
 initial begin #20000000;$fatal(1,"capture watchdog");end
endmodule
