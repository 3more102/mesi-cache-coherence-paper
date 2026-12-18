`timescale 1ns/1ps
module tb_mesi_pair #(parameter integer BUS_CYCLES=3);
 reg clk=0; always #5 clk=~clk;
 reg rst=1;
 reg [1:0] valid=0, wr=0;
 reg [11:0] addr=0;
 reg [63:0] data=0;
 wire [1:0] ready, done;
 wire [63:0] out;
 wire busy, own, inv, wb, local_done;
 mesi_pair #(.BUS_CYCLES(BUS_CYCLES)) dut(clk,rst,valid,wr,addr,data,ready,done,out,busy,own,inv,wb,local_done);
 integer cycles=0, occupations=0, owns=0, invalidations=0, backups=0, locals=0, checks=0;
 reg [31:0] expected [0:63];
 integer lat;
 task monitor_sample;
  integer s;
  begin
   for(s=0;s<4;s=s+1)
    if(dut.tags[0][s]===dut.tags[1][s] && dut.state[0][s]!=0 && dut.state[1][s]!=0) begin
     if(dut.state[0][s]!==1 || dut.state[1][s]!==1) $fatal(1,"exclusive ownership invariant");
     if(dut.cache[0][s]!==dut.cache[1][s]) $fatal(1,"divergent shared data");
    end
  end
 endtask
 always @(posedge clk) begin
  cycles=cycles+1;
  if(!rst && busy) occupations=occupations+1;
  #2;
  if(!rst) begin
   owns=owns+own; invalidations=invalidations+inv;
   backups=backups+wb; locals=locals+local_done; monitor_sample();
  end
 end
 task clear;
  integer i;
  begin
   @(negedge clk); rst=1; valid=0;
   repeat(2) @(negedge clk);
   rst=0;
   for(i=0;i<64;i=i+1) expected[i]=0;
  end
 endtask
 task issue(input integer core,input bit writing,input [5:0] a,input [31:0] v);
  integer start_at;
  begin
   @(negedge clk);
   valid[core]=1; wr[core]=writing; addr[6*core+:6]=a; data[32*core+:32]=v;
   @(posedge clk); if(!ready[core]) $fatal(1,"single request not accepted");
   #3; start_at=cycles;
   while(!done[core]) begin @(posedge clk); #3; end
   lat=cycles-start_at;
   if(writing) expected[a]=v;
   if(out[32*core+:32]!==expected[a]) $fatal(1,"port=%0d addr=%0d value=%h expected=%h",core,a,out[32*core+:32],expected[a]);
   checks=checks+1;
   valid[core]=0;
  end
 endtask
 task pattern(input integer mode, input [5:0] y);
  integer i, t, o, v, w, l, b, total_lat, peak_lat;
  begin
   clear();
   issue(1,1,y,32'hbbbb); issue(0,1,0,32'haaaa);
   // Establish read-shared initial state in the read-only workload.
   if(mode==3) issue(1,0,0,0);
   t=cycles; o=owns; v=invalidations; w=backups; l=locals; b=occupations;
   total_lat=0; peak_lat=0;
   for(i=0;i<32;i=i+1) begin
    issue(i%2,mode!=3 && (mode!=4 || i%2==0),i%2 ? y : 6'd0,32'd100+i);
    total_lat=total_lat+lat;
    if(lat>peak_lat) peak_lat=lat;
   end
   case(mode)
    0, 2: if(owns-o!=31 || invalidations-v!=31 || backups-w!=0 || locals-l!=1)
     $fatal(1,"unexpected alternating ownership counters");
    1, 3: if(owns-o!=0 || invalidations-v!=0 || backups-w!=0 || locals-l!=32)
     $fatal(1,"unexpected local-only workload counters");
    4: if(owns-o!=15 || invalidations-v!=15 || backups-w!=16 || locals-l!=1)
     $fatal(1,"unexpected producer-consumer counters");
   endcase
   if(cycles-t!=32+total_lat || occupations-b!=total_lat) $fatal(1,"measurement accounting");
   $display("%0d,%0d,%0d,32,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
     BUS_CYCLES,mode,y,cycles-t,owns-o,invalidations-v,backups-w,locals-l,occupations-b,total_lat,peak_lat);
   // Untimed readback from the other cache for each of the two words.
   issue(1,0,0,0); issue(0,0,y,0);
  end
 endtask
 task burst_pattern(input integer burst, input [5:0] y);
  integer i, core, o, v, w, l, b, ticks, total_lat, peak_lat, transfers;
  integer ordinal [0:1];
  begin
   clear();
   issue(1,1,y,32'hbbbb); issue(0,1,0,32'haaaa);
   ticks=cycles; o=owns; v=invalidations; w=backups; l=locals; b=occupations;
   total_lat=0; peak_lat=0; ordinal[0]=0; ordinal[1]=0;
   for(i=0;i<32;i=i+1) begin
    core=(i/burst)%2;
    issue(core,1,(core==0 ? 6'd0 : y),32'd100+32*core+ordinal[core]);
    ordinal[core]=ordinal[core]+1;
    total_lat=total_lat+lat;
    if(lat>peak_lat) peak_lat=lat;
   end
   transfers = (y==6'd1 ? 32/burst-1 : 0);
   if(ordinal[0]!=16 || ordinal[1]!=16 || owns-o!=transfers ||
      invalidations-v!=transfers || backups-w!=0 || locals-l!=32-transfers)
     $fatal(1,"burst counter mismatch");
   if(cycles-ticks!=32+BUS_CYCLES*transfers ||
      occupations-b!=BUS_CYCLES*transfers || total_lat!=occupations-b)
     $fatal(1,"burst latency/occupancy mismatch");
   $display("%0d,%0d,%0d,32,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
      BUS_CYCLES,burst,y,cycles-ticks,owns-o,invalidations-v,backups-w,locals-l,
      occupations-b,total_lat,peak_lat);
   // The same final value per writer is required in every schedule.
   if(expected[0]!==32'd115 || expected[y]!==32'd147) $fatal(1,"burst values");
   issue(1,0,0,0); issue(0,0,y,0);
  end
 endtask
 task contended(input [5:0] y);
  integer c, n, t, o, v, w, l, b, completed, first_offer;
  integer sum_wait,sum_svc,peak_wait,peak_e2e,overlap,last_port;
  integer offered_at [0:1], accepted_at [0:1], retired [0:1];
  reg [1:0] pending_response, take;
  begin
   clear();
   issue(1,1,y,32'hbbbb); issue(0,1,0,32'haaaa);
   t=cycles; o=owns; v=invalidations; w=backups; l=locals; b=occupations;
   completed=0; sum_wait=0; sum_svc=0; peak_wait=0; peak_e2e=0;
   overlap=0; last_port=0; pending_response=0; first_offer=-1;
   retired[0]=0; retired[1]=0; offered_at[0]=-1; offered_at[1]=-1;
   while(completed<32) begin
    @(negedge clk);
    for(c=0;c<2;c=c+1) if(!valid[c] && !pending_response[c] && retired[c]<16) begin
     valid[c]=1; wr[c]=1;
     addr[6*c+:6]=(c==0 ? 6'd0 : y);
     data[32*c+:32]=32'd100+32*c+retired[c];
     offered_at[c]=cycles+1;
     if(first_offer<0) first_offer=cycles+1;
    end
    @(posedge clk);
    take=valid & ready;
    if(valid==2'b11) overlap=overlap+1;
    if(take==2'b11) $fatal(1,"two accepts on one edge");
    #3;
    for(c=0;c<2;c=c+1) if(take[c]) begin
     if(pending_response[c] || last_port==c) $fatal(1,"contention order");
     last_port=c; valid[c]=0; pending_response[c]=1; accepted_at[c]=cycles;
     n=cycles-offered_at[c]; sum_wait=sum_wait+n;
     if(n>peak_wait) peak_wait=n;
    end
    if(done==2'b11) $fatal(1,"two responses on one edge");
    for(c=0;c<2;c=c+1) if(done[c]) begin
     if(!pending_response[c]) $fatal(1,"unmatched response");
     expected[c==0 ? 6'd0 : y]=32'd100+32*c+retired[c];
     if(out[32*c+:32]!==expected[c==0 ? 6'd0 : y]) $fatal(1,"contended write value");
     sum_svc=sum_svc+cycles-accepted_at[c];
     if(cycles-offered_at[c]>peak_e2e) peak_e2e=cycles-offered_at[c];
     pending_response[c]=0; retired[c]=retired[c]+1; completed=completed+1; checks=checks+1;
    end
   end
   n=(y==6'd1 ? 32 : 0);
   if(retired[0]!=16 || retired[1]!=16 || overlap==0 || owns-o!=n ||
       invalidations-v!=n || backups-w!=0 || locals-l!=32-n ||
       sum_svc!=occupations-b || occupations-b!=n*BUS_CYCLES ||
       cycles-first_offer+1!=32+sum_svc)
       $fatal(1,"contention counters");
   $display("%0d,%0d,32,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
      BUS_CYCLES,y,cycles-first_offer+1,owns-o,invalidations-v,backups-w,
      occupations-b,sum_wait,sum_svc,peak_wait,peak_e2e,overlap);
   issue(1,0,0,0); issue(0,0,y,0);
  end
 endtask
 task tag_trace(input integer mode);
  integer i,c,t,o,v,w,l,b,hits,upgrades,misses,tag_should,up_should,own_should;
  reg [5:0] y,a;
  reg [1:0] st;
  begin
   clear();
   y=(mode==2 ? 6'd1 : 6'd2);
   // Independent lines warm in Exclusive, or preload a clean peer copy.
   issue(0,0,0,0); issue(1,0,y,0);
   if(mode==1) begin issue(1,0,0,0); issue(0,0,y,0); end
   t=cycles; o=owns; v=invalidations; w=backups; l=locals; b=occupations;
   hits=0; upgrades=0; misses=0;
   for(i=0;i<32;i=i+1) begin
    c=i%2; a=(c ? y : 6'd0);
    // No other request is active between serial calls. Read raw state and tag
    // before driving the request rather than reusing the local-completion pulse.
    st=dut.state[c][a[2:1]];
    if(st!=0 && dut.tags[c][a[2:1]]==a[5:3]) begin
     hits=hits+1;
     if(st==1) upgrades=upgrades+1;
    end else misses=misses+1;
    issue(c,1,a,32'd100+i);
   end
   case(mode)
     0: begin tag_should=32; up_should=0; own_should=0; end
     1: begin tag_should=32; up_should=2; own_should=2; end
     2: begin tag_should=1; up_should=1; own_should=32; end
     default: $fatal(1,"unknown classification scenario");
   endcase
   if(hits!=tag_should || upgrades!=up_should || hits+misses!=32 ||
      owns-o!=own_should || invalidations-v!=own_should || backups-w!=0 ||
      locals-l!=32-own_should || hits!=locals-l+upgrades ||
      occupations-b!=BUS_CYCLES*own_should || cycles-t!=32+occupations-b)
     $fatal(1,"tag trace counts");
   $display("%0d,%0d,32,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
      BUS_CYCLES,mode,cycles-t,hits,misses,upgrades,locals-l,owns-o,invalidations-v,occupations-b);
   issue(1,0,0,0); issue(0,0,y,0);
  end
 endtask
 integer k, first, second;
 integer burst;
 reg [31:0] seed=32'h125af985;
 initial begin
  if($test$plusargs("tag_trace")) begin
   $display("bus_cycles,mode,requests,window_cycles,tag_hits,tag_misses,shared_write_hits,local_completions,ownership,invalidations,busy_cycles");
   tag_trace(0); tag_trace(1); tag_trace(2);
   $display("PASS tag_checks=%0d",checks);
   $finish;
  end
  if($test$plusargs("contention")) begin
   $display("bus_cycles,y,requests,window_cycles,ownership,invalidations,writebacks,busy_cycles,total_wait,total_service,peak_wait,peak_offer_to_response,dual_offer_cycles");
   contended(6'd1); contended(6'd2);
   $display("PASS contention_checks=%0d",checks);
   $finish;
  end
  if($test$plusargs("burst_sweep")) begin
   $display("bus_cycles,burst_size,y,requests,window_cycles,ownership,invalidations,writebacks,local_completions,busy_cycles,total_latency,peak_latency");
   for(burst=1;burst<=16;burst=burst*2) begin
    burst_pattern(burst,6'd1);
    burst_pattern(burst,6'd2);
   end
   $display("PASS burst_checks=%0d",checks);
   $finish;
  end
  clear();
  issue(0,0,0,0); if(dut.state[0][0]!==2) $fatal(1,"cold fill not E");
  issue(0,1,0,15); if(dut.state[0][0]!==3 || lat!==0) $fatal(1,"E to M not local");
  issue(1,0,0,0); if(dut.state[0][0]!==1 || dut.state[1][0]!==1) $fatal(1,"M read snoop not shared");
  issue(1,1,1,42); if(dut.state[0][0]!==0 || dut.state[1][0]!==3) $fatal(1,"S upgrade");
  issue(1,1,8,77); issue(0,0,1,0); issue(0,0,0,0);
  // Two arrivals in one cycle. After reset, port 0 must be served first.
  clear();
  @(negedge clk); valid=3; wr=3; addr={6'd1,6'd0}; data={32'd41,32'd11};
  first=-1; second=-1;
  while(second<0) begin
   @(posedge clk); #3;
   if(|done) begin
    if(done!=1 && done!=2) $fatal(1,"simultaneous retire");
    if(first<0) first=done[0] ? 0 : 1;
    else second=done[0] ? 0 : 1;
    valid=valid & ~done; checks=checks+1;
   end
  end
  if(first!=0 || second!=1) $fatal(1,"arbitration order");
  expected[0]=11; expected[1]=41;
  issue(1,0,0,0); issue(0,0,1,0);
  clear();
  for(k=0;k<640;k=k+1) begin
   seed=seed ^ (seed<<13); seed=seed ^ (seed>>17); seed=seed ^ (seed<<5);
   issue({31'd0,seed[7]},seed[8],seed[5:0],seed);
  end
  for(k=0;k<64;k=k+1) begin
   issue(0,0,k[5:0],0); issue(1,0,k[5:0],0);
  end
  $display("bus_cycles,mode,y,requests,window_cycles,ownership,invalidations,writebacks,local_completions,busy_cycles,total_latency,peak_latency");
  pattern(0,6'd1); pattern(1,6'd2); pattern(2,6'd0); pattern(3,6'd0); pattern(4,6'd0);
  $display("PASS checked_responses=%0d",checks);
  $finish;
 end
 initial begin #1000000; $fatal(1,"testbench timeout"); end
endmodule
