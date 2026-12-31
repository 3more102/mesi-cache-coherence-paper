`timescale 1ns/1ps
// Replay an independent host-generated finite transition closure through RTL.
module exhaustive_replay #(parameter integer LINE_WORDS=2,BUS_CYCLES=1);
 reg clk=0,rst=1;
 always #5 clk=~clk;
 reg [1:0] req=0,wr=0;
 reg [11:0] addr=0;
 reg [63:0] data=0;
 wire [1:0] ready,valid;
 wire [63:0] response;
 wire busy,own,inv,wb,hit;
 wire [31:0] copies;
 mesi_multi #(.PORTS(2),.LINE_WORDS(LINE_WORDS),.BUS_CYCLES(BUS_CYCLES))
 dut(clk,rst,req,wr,addr,data,ready,valid,response,busy,own,inv,wb,hit,copies);
 string vecfile;
 integer fd,rc,traces,trace_id,kind,steps,j,cycles=0,actions=0,edges=0,probes=0;
 integer mask,w0,w1,a0,a1,port,intervals,eown,ecopies,eevict,edirty,ehit;
 reg [31:0] v0,v1,eresponse,word_value;
 integer p,s,w,l,st,tag,turn_expected;
 integer snapshot_states=0,snapshot_tags=0,snapshot_cache=0,snapshot_memory=0;
 integer evictions=0,dirty_reads=0,local_hits=0,inv_events=0,inv_copies=0;
 integer step_cycle,delay_cycles;
 reg want_event,want_response;
 reg [1:0] accept_mask;

 task automatic check_edge(input integer elapsed);
  begin
   want_response=(elapsed==delay_cycles);
   want_event=(eevict && elapsed==BUS_CYCLES) ||
              (edirty && want_response);
   #1;
   if(valid!==(want_response ? (2'b01<<port):2'b00))
    $fatal(1,"RESPONSE trace=%0d step=%0d elapsed=%0d valid=%b",trace_id,j,elapsed,valid);
   if(busy!==(!want_response))
    $fatal(1,"BUSY trace=%0d step=%0d elapsed=%0d",trace_id,j,elapsed);
   if(own!==(want_response && eown!=0) || inv!==(want_response && ecopies!=0) ||
      wb!==want_event || hit!==(want_response && ehit!=0) ||
      copies!==(want_response ? ecopies:0))
    $fatal(1,"EVENT trace=%0d step=%0d elapsed=%0d",trace_id,j,elapsed);
   if(want_response && response[32*port+:32]!==eresponse)
    $fatal(1,"DATA trace=%0d step=%0d got=%h expected=%h",trace_id,j,response[32*port+:32],eresponse);
   cycles++;
  end
 endtask

 initial begin
  if(!$value$plusargs("vectors=%s",vecfile)) $fatal(1,"missing vector file");
  fd=$fopen(vecfile,"r");
  if(fd==0 || $fscanf(fd,"%d",traces)!=1 || traces<1) $fatal(1,"invalid header");
  @(negedge clk);
  for(trace_id=0;trace_id<traces;trace_id++) begin
   if($fscanf(fd,"%d %d",kind,steps)!=2 || !(kind==0 || kind==1) || steps<1 || steps>64)
    $fatal(1,"invalid trace record trace=%0d",trace_id);
   if(kind==0) edges++; else probes++;
   // No state forcing: each representative prefix starts at a real RTL reset.
   rst=1;req=0;
   @(posedge clk);#1;cycles++;
   if(valid!==0 || busy!==0 || {own,inv,wb,hit}!==0 || copies!==0)
    $fatal(1,"RESET trace=%0d",trace_id);
   @(negedge clk);rst=0;
   for(j=0;j<steps;j++) begin
    rc=$fscanf(fd,"%d %d %d %d %d %d %d %d %d %d %d %d %d %d %d",
          mask,w0,a0,v0,w1,a1,v1,port,eresponse,intervals,eown,ecopies,eevict,edirty,ehit);
    if(rc!=15 || port<0 || port>1 || mask<1 || mask>3 || !(mask&(1<<port)))
      $fatal(1,"invalid operation trace=%0d step=%0d",trace_id,j);
    // If a previous paired probe still has a pending offer, its record must
    // be repeated unchanged, not canceled or replaced at this boundary.
    if((req&~mask[1:0])!=0 ||
       (req[0] && ({wr[0],addr[5:0],data[31:0]}!=={w0[0],a0[5:0],v0})) ||
       (req[1] && ({wr[1],addr[11:6],data[63:32]}!=={w1[0],a1[5:0],v1})))
       $fatal(1,"invalid stable vector offer trace=%0d step=%0d",trace_id,j);
    req=mask[1:0];wr={w1[0],w0[0]};addr={a1[5:0],a0[5:0]};data={v1,v0};
    delay_cycles=BUS_CYCLES*intervals;
    @(posedge clk);
    accept_mask=2'b01<<port;
    if(ready!==accept_mask)
      $fatal(1,"GRANT trace=%0d step=%0d mask=%b got=%b expected=%b",trace_id,j,req,ready,accept_mask);
    check_edge(0);
    @(negedge clk);req=req&~accept_mask;
    for(step_cycle=1;step_cycle<=delay_cycles;step_cycle++) begin
     @(posedge clk);
     if(ready!==0) $fatal(1,"BUS_GRANT trace=%0d step=%0d elapsed=%0d",trace_id,j,step_cycle);
     check_edge(step_cycle);
     @(negedge clk);
    end
    actions++;evictions+=eevict;dirty_reads+=edirty;local_hits+=ehit;
    inv_events+=(ecopies!=0);inv_copies+=ecopies;
   end
   if(req!=0) $fatal(1,"trace ended with unaccepted offer");
   if($fscanf(fd,"%d",turn_expected)!=1 || dut.turn!==turn_expected)
    $fatal(1,"TURN trace=%0d got=%0d expected=%0d",trace_id,dut.turn,turn_expected);
   for(p=0;p<2;p++) for(s=0;s<4;s++) begin
    if($fscanf(fd,"%d %d",st,tag)!=2 || dut.state[p][s]!==st[1:0])
      $fatal(1,"STATE trace=%0d port=%0d set=%0d got=%0d expected=%0d",trace_id,p,s,dut.state[p][s],st);
    snapshot_states++;
    if(st!=0) begin
     if(dut.tags[p][s]!==tag) $fatal(1,"TAG trace=%0d port=%0d set=%0d",trace_id,p,s);
     snapshot_tags++;
    end
    for(w=0;w<LINE_WORDS;w++) begin
     if($fscanf(fd,"%d",word_value)!=1) $fatal(1,"invalid cache vector");
     if(st!=0) begin
      if(dut.cache[p][s][32*w+:32]!==word_value)
       $fatal(1,"CACHE trace=%0d port=%0d set=%0d word=%0d",trace_id,p,s,w);
      snapshot_cache++;
     end
    end
   end
   for(l=0;l<64/LINE_WORDS;l++) for(w=0;w<LINE_WORDS;w++) begin
    if($fscanf(fd,"%d",word_value)!=1 || dut.mem[l][32*w+:32]!==word_value)
      $fatal(1,"MEMORY trace=%0d line=%0d word=%0d",trace_id,l,w);
    snapshot_memory++;
   end
  end
  if($fscanf(fd,"%d",rc)==1) $fatal(1,"extra vector records");
  $fclose(fd);
  $display("PASS words=%0d latency=%0d traces=%0d edges=%0d paired_probes=%0d actions=%0d cycles=%0d evictions=%0d dirtyreads=%0d hits=%0d inv_events=%0d inv_copies=%0d states=%0d tags=%0d cache_words=%0d memory_words=%0d",
      LINE_WORDS,BUS_CYCLES,traces,edges,probes,actions,cycles,evictions,dirty_reads,local_hits,inv_events,inv_copies,snapshot_states,snapshot_tags,snapshot_cache,snapshot_memory);
  $finish;
 end
 initial begin #1000000000;$fatal(1,"watchdog timeout");end
endmodule
