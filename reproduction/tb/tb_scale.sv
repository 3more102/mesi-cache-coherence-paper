`timescale 1ns/1ps
module tb_scale #(parameter PORTS=4, BUS_CYCLES=3, LINE_WORDS=2);
 reg clk=0; always #5 clk=~clk;
 reg rst=1;
 reg [PORTS-1:0] req=0,wr=0;
 reg [6*PORTS-1:0] addr=0;
 reg [32*PORTS-1:0] din=0;
 wire [PORTS-1:0] ready,done;
 wire [32*PORTS-1:0] dout;
 wire busy,own,inv,wb,local_hit;
 wire [31:0] copies;
 mesi_multi #(.PORTS(PORTS),.BUS_CYCLES(BUS_CYCLES),.LINE_WORDS(LINE_WORDS))
 dut(clk,rst,req,wr,addr,din,ready,done,dout,busy,own,inv,wb,local_hit,copies);
 integer cycles=0;
 always @(posedge clk) cycles=cycles+1;
 reg [31:0] expected [0:63];
 task reset_model;
  integer i;
  begin
   @(negedge clk); rst=1; req=0;
   repeat(2) @(negedge clk);
   rst=0;
   for(i=0;i<64;i=i+1) expected[i]=0;
  end
 endtask
 task read_word(input integer p, input [5:0] a);
  begin
   @(negedge clk); req[p]=1; wr[p]=0; addr[6*p+:6]=a;
   @(posedge clk); if(!ready[p]) $fatal(1,"read not accepted");
   #3; req[p]=0;
   while(!done[p]) begin @(posedge clk); #3; end
   if(dout[32*p+:32]!==expected[a]) $fatal(1,"readback mismatch %0d %0d",p,a);
  end
 endtask
 function automatic integer address_for(input integer p,input integer mode);
  address_for=mode==0 ? LINE_WORDS*p : (p%LINE_WORDS);
 endfunction
 task measure(input integer mode);
  integer reader,c,a,retired_total,first,last,round,s_wait,s_service,peak_wait,peak_e2e,num_own,num_inv,num_wb,s_inv,busy_edges;
  integer accepted_at[PORTS],offered_at[PORTS],retired[PORTS];
  reg [PORTS-1:0] outstanding,fire;
  reg was_busy;
  begin
   reset_model();
   // Port 0 is warmed last, fixing the initial round-robin choice to port 1.
   for(c=PORTS-1;c>=0;c=c-1) read_word(c,address_for(c,mode));
   s_wait=0;s_service=0;peak_wait=0;peak_e2e=0;first=-1;num_own=0;num_inv=0;num_wb=0;
   busy_edges=0;s_inv=0;retired_total=0;round=1;outstanding=0;last=-1;
   for(c=0;c<PORTS;c=c+1) retired[c]=0;
   while(retired_total<64) begin
    @(negedge clk);
    for(c=0;c<PORTS;c=c+1) if(!req[c] && !outstanding[c] && retired[c]<64/PORTS) begin
     req[c]=1;wr[c]=1;addr[6*c+:6]=address_for(c,mode);
     din[32*c+:32]=32'd1000+128*c+retired[c];
     offered_at[c]=cycles+1; if(first<0) first=cycles+1;
    end
    @(posedge clk); fire=ready&req;was_busy=busy;
    if($countones(fire)>1) $fatal(1,"multiple accepts");
    #3;
    if(was_busy)busy_edges=busy_edges+1;
    num_own=num_own+own;num_inv=num_inv+inv;num_wb=num_wb+wb;s_inv=s_inv+copies;
    for(c=0;c<PORTS;c=c+1) if(fire[c]) begin
     if(c!=round || outstanding[c]) $fatal(1,"grant %0d expected %0d",c,round);
     round=(c+1)%PORTS; outstanding[c]=1;req[c]=0;accepted_at[c]=cycles;
     s_wait=s_wait+cycles-offered_at[c];
     if(cycles-offered_at[c]>peak_wait) peak_wait=cycles-offered_at[c];
    end
    if($countones(done)>1) $fatal(1,"multiple responses");
    for(c=0;c<PORTS;c=c+1) if(done[c]) begin
     if(!outstanding[c]) $fatal(1,"unexpected response");
     a=address_for(c,mode);expected[a]=32'd1000+128*c+retired[c];
     if(dout[32*c+:32]!==expected[a]) $fatal(1,"store response value");
     retired[c]=retired[c]+1;retired_total=retired_total+1;outstanding[c]=0;last=cycles;
     s_service=s_service+cycles-accepted_at[c];
     if(cycles-offered_at[c]>peak_e2e) peak_e2e=cycles-offered_at[c];
    end
   end
   if(s_service!=busy_edges || last-first+1!=64+busy_edges ||
     num_own!=(mode==0 ? 0:64) || num_inv!=num_own || num_wb!=0 ||
     s_inv!=(mode==0 ? 0:64+PORTS-2)) $fatal(1,"scaling counters");
   for(c=0;c<PORTS;c=c+1) if(retired[c]!=64/PORTS) $fatal(1,"unbalanced retirement");
   $display("%0d,%0d,%0d,64,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
     PORTS,BUS_CYCLES,mode,last-first+1,num_own,num_inv,s_inv,num_wb,busy_edges,s_wait,s_service,peak_wait,peak_e2e);
   if(LINE_WORDS==2) begin
    for(c=0;c<PORTS;c=c+1) read_word((c+1)%PORTS,address_for(c,mode));
   end else begin
    // In the new experiment, every word is read through every port.
    for(reader=0;reader<PORTS;reader=reader+1)
     for(c=0;c<PORTS;c=c+1) read_word(reader,address_for(c,mode));
   end
  end
 endtask
 initial begin
  $display("ports,bus_cycles,mode,requests,window_cycles,ownership,invalidation_events,invalidated_copies,writebacks,busy_cycles,total_wait,total_service,peak_wait,peak_offer_to_response");
  measure(0);measure(1);$display("PASS 128 measured store responses");$finish;
 end
 initial begin #1000000;$fatal(1,"timeout");end
endmodule
