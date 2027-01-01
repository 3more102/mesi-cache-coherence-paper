`timescale 1ns/1ps
// Independent integer-address directory and architectural word scoreboard.
module protocol_scoreboard #(
 parameter integer PORTS=4, BUS_CYCLES=3, LINE_WORDS=2,
 parameter integer SEED=1, RANDOM_CYCLES=2500
);
 localparam I=0,S=1,E=2,M=3;
 localparam LINES=64/LINE_WORDS;
 reg clk=0,rst=1;
 always #5 clk=~clk;
 reg [PORTS-1:0] req=0,wr=0;
 reg [6*PORTS-1:0] addr=0;
 reg [32*PORTS-1:0] data=0;
 wire [PORTS-1:0] ready,valid;
 wire [32*PORTS-1:0] response;
 wire busy,own,inv,wb,hit;
 wire [31:0] copies;
 mesi_multi #(.PORTS(PORTS),.BUS_CYCLES(BUS_CYCLES),.LINE_WORDS(LINE_WORDS))
 dut(clk,rst,req,wr,addr,data,ready,valid,response,busy,own,inv,wb,hit,copies);

 // Model is indexed by full word and line IDs, not RTL tag slices.
 reg [31:0] latest[0:63], memory[0:63];
 integer holders[0:PORTS-1][0:LINES-1];
 integer resident[0:PORTS-1][0:3];
 integer cycles=0, next_port=0, p_owner=-1,p_address=0,p_deadline=0,p_eviction=0;
 reg pending=0,p_write=0;
 reg [31:0] p_data=0;
 reg [PORTS-1:0] accepted_mask=0;
 integer accepts=0,completions=0,canceled=0,reset_events=0;
 integer multi_offers=0,dirty_evictions=0,dirty_reads=0,upgrades=0,local_e_writes=0;
 integer inv_events=0,inv_copies=0,local_hits=0,state_checks=0,data_checks=0,memory_checks=0;
 integer max_copies=0;
 reg [PORTS-1:0] completed_ports=0, written_ports=0, read_ports=0;
 integer evict_resets=0,snoop_resets=0,wait_checks=0,tag_checks=0,invariant_checks=0;
 reg [PORTS-1:0] held_req=0,held_wr=0;
 reg [6*PORTS-1:0] held_addr=0;
 reg [32*PORTS-1:0] held_data=0;
 integer selected,scan,p,l,s,w,old_line,current_state,peer_count,dirty_source,expected_copies;
 reg expected_owner,expected_inv,expected_wb,expected_hit;
 reg [PORTS-1:0] expected_ready,expected_valid;
 reg [31:0] expected_response;
 integer actual_line,expected_state,modified_count;

 task automatic reset_model;
  integer a,b;
  begin
   for(a=0;a<64;a++) begin latest[a]=0;memory[a]=0;end
   for(a=0;a<PORTS;a++) begin
    for(b=0;b<LINES;b++) holders[a][b]=I;
    for(b=0;b<4;b++) resident[a][b]=-1;
   end
   pending=0;next_port=0;p_owner=-1;p_eviction=0;
  end
 endtask

 // Check grants before the rising edge's register updates; all subsequent
 // expectations are derived from this independent model and the offered tuple.
 always @(posedge clk) begin
  cycles=cycles+1;
  expected_ready=0;expected_valid=0;accepted_mask=0;
  expected_owner=0;expected_inv=0;expected_wb=0;expected_hit=0;
  expected_copies=0;expected_response=0;
  selected=-1;
  if(!rst && !pending) begin
   for(scan=0;scan<PORTS;scan++) begin
    p=(next_port+scan)%PORTS;
    if(selected<0 && req[p]) selected=p;
   end
   if(selected>=0) expected_ready[selected]=1;
  end
  if(!(cycles==1 && rst) && ready!==expected_ready)
   $fatal(1,"GRANT cycle=%0d got=%b expected=%b",cycles,ready,expected_ready);
  if(!rst) begin
   for(p=0;p<PORTS;p++) if(held_req[p]) begin
    if(req[p]!==1'b1 || wr[p]!==held_wr[p] ||
       addr[6*p+:6]!==held_addr[6*p+:6] || data[32*p+:32]!==held_data[32*p+:32])
     $fatal(1,"OFFER_STABILITY cycle=%0d port=%0d",cycles,p);
    wait_checks++;
   end
   held_req=req&~expected_ready;held_wr=wr;held_addr=addr;held_data=data;
  end else held_req=0;
  if(rst) begin
   if(pending) begin
    canceled++;
    if(p_eviction>0) evict_resets++; else snoop_resets++;
   end
   reset_events++;
   reset_model();
  end else begin
   if($countones(req)>1) multi_offers++;
   if(selected>=0) begin
    accepts++;accepted_mask[selected]=1;
    next_port=(selected+1)%PORTS;
    p_owner=selected;p_address=addr[6*selected+:6];p_data=data[32*selected+:32];p_write=wr[selected];
    l=p_address/LINE_WORDS;s=l%4;old_line=resident[selected][s];
    current_state=holders[selected][l];
    if(old_line==l && current_state!=I && (!p_write || current_state!=S)) begin
     if(p_write) begin
      if(current_state==E) local_e_writes++;
      latest[p_address]=p_data;holders[selected][l]=M;
     end
     expected_valid[selected]=1;expected_response=latest[p_address];expected_hit=1;
    end else begin
     if(old_line==l && current_state==S && p_write) upgrades++;
     pending=1;p_eviction=0;
     if(old_line>=0 && old_line!=l && holders[selected][old_line]==M)
      p_eviction=cycles+BUS_CYCLES;
     p_deadline=cycles+BUS_CYCLES+(p_eviction>0 ? BUS_CYCLES : 0);
    end
   end else if(pending) begin
    l=p_address/LINE_WORDS;s=l%4;
    if(p_eviction>0 && cycles==p_eviction) begin
     old_line=resident[p_owner][s];
     if(old_line<0 || holders[p_owner][old_line]!=M) $fatal(1,"scoreboard eviction invariant");
     for(w=0;w<LINE_WORDS;w++) memory[old_line*LINE_WORDS+w]=latest[old_line*LINE_WORDS+w];
     holders[p_owner][old_line]=I;resident[p_owner][s]=-1;
     p_eviction=0;expected_wb=1;dirty_evictions++;
    end
    if(cycles==p_deadline) begin
     old_line=resident[p_owner][s];
     if(old_line>=0 && old_line!=l) holders[p_owner][old_line]=I;
     peer_count=0;dirty_source=-1;
     for(p=0;p<PORTS;p++) if(p!=p_owner && holders[p][l]!=I) begin
      peer_count++;
      if(holders[p][l]==M) dirty_source=p;
      if(p_write) begin holders[p][l]=I;resident[p][s]=-1;end
      else holders[p][l]=S;
     end
     if(dirty_source>=0 && !p_write) begin
      for(w=0;w<LINE_WORDS;w++) memory[l*LINE_WORDS+w]=latest[l*LINE_WORDS+w];
      expected_wb=1;dirty_reads++;
     end
     if(p_write) begin
      latest[p_address]=p_data;
      holders[p_owner][l]=M;
      expected_owner=1;expected_copies=peer_count;expected_inv=(peer_count!=0);
     end else holders[p_owner][l]=(peer_count==0 ? E:S);
     resident[p_owner][s]=l;
     pending=0;
     expected_valid[p_owner]=1;expected_response=latest[p_address];
    end
   end
  end
  #1;
  if(valid!==expected_valid)
   $fatal(1,"RESPONSE cycle=%0d got=%b expected=%b",cycles,valid,expected_valid);
  if(busy!==pending)
   $fatal(1,"BUSY cycle=%0d got=%b expected=%b",cycles,busy,pending);
  if({own,inv,wb,hit}!=={expected_owner,expected_inv,expected_wb,expected_hit} ||
      copies!==expected_copies)
   $fatal(1,"EVENT cycle=%0d got=%b/%b/%b/%b/%0d expected=%b/%b/%b/%b/%0d",
     cycles,own,inv,wb,hit,copies,expected_owner,expected_inv,expected_wb,expected_hit,expected_copies);
  if(expected_valid!=0) begin
   if(response[32*p_owner+:32]!==expected_response)
    $fatal(1,"DATA cycle=%0d port=%0d got=%h expected=%h",cycles,p_owner,response[32*p_owner+:32],expected_response);
   completions++;
   completed_ports[p_owner]=1;
   if(p_write) written_ports[p_owner]=1; else read_ports[p_owner]=1;
  end
  if(expected_inv) inv_events++;
  inv_copies+=expected_copies;
  if(expected_copies>max_copies) max_copies=expected_copies;
  if(expected_hit) local_hits++;

  // Compare complete directory/cache valid contents/backing memory on every
  // edge, including busy, dirty eviction, reset and grant-with-local-hit.
  for(p=0;p<PORTS;p++) for(s=0;s<4;s++) begin
   actual_line=resident[p][s];
   expected_state=(actual_line<0 ? I:holders[p][actual_line]);
   if(dut.state[p][s]!==expected_state[1:0])
    $fatal(1,"STATE cycle=%0d port=%0d set=%0d got=%0d expected=%0d",cycles,p,s,dut.state[p][s],expected_state);
   state_checks++;
   if(actual_line>=0) begin
    if(dut.tags[p][s]!==actual_line/4)
     $fatal(1,"TAG cycle=%0d port=%0d set=%0d got=%0d expected=%0d",cycles,p,s,dut.tags[p][s],actual_line/4);
    tag_checks++;
    for(w=0;w<LINE_WORDS;w++) begin
     if(dut.cache[p][s][32*w+:32]!==latest[actual_line*LINE_WORDS+w])
      $fatal(1,"CACHE cycle=%0d port=%0d line=%0d word=%0d",cycles,p,actual_line,w);
     data_checks++;
    end
   end
  end
  for(l=0;l<LINES;l++) begin
   peer_count=0;dirty_source=0;modified_count=0;
   for(p=0;p<PORTS;p++) if(holders[p][l]!=I) begin
    peer_count++;
    if(holders[p][l]==M || holders[p][l]==E) dirty_source++;
    if(holders[p][l]==M) modified_count++;
   end
   if(dirty_source>1 || (dirty_source==1 && peer_count!=1))
    $fatal(1,"exclusive ownership invariant cycle=%0d line=%0d",cycles,l);
   for(w=0;w<LINE_WORDS;w++) begin
    if(dut.mem[l][32*w+:32]!==memory[l*LINE_WORDS+w])
     $fatal(1,"MEMORY cycle=%0d line=%0d word=%0d got=%h expected=%h",cycles,l,w,dut.mem[l][32*w+:32],memory[l*LINE_WORDS+w]);
    memory_checks++;
    if(modified_count==0 && memory[l*LINE_WORDS+w]!==latest[l*LINE_WORDS+w])
     $fatal(1,"CLEAN_MEMORY cycle=%0d line=%0d word=%0d",cycles,l,w);
    invariant_checks++;
   end
  end
 end

 task automatic offer(input integer port,input reg write_req,input integer word_addr,input reg [31:0] value,input reg drain);
  begin
   @(negedge clk);
   req[port]=1;wr[port]=write_req;addr[6*port+:6]=word_addr;data[32*port+:32]=value;
   @(negedge clk);
   while(!accepted_mask[port]) @(negedge clk);
   req[port]=0;
   if(drain) while(pending) @(negedge clk);
  end
 endtask
 task automatic reset_now;
  begin
   rst=1;req=0;
   repeat(2) @(negedge clk);
   rst=0;
  end
 endtask

 function automatic [31:0] next_random(input [31:0] v);
  reg[31:0] x;
  begin x=v^(v<<13);x=x^(x>>17);x=x^(x<<5);next_random=x;end
 endfunction

 integer j,k,word_address;
 reg[31:0] random_word;
 initial begin
  random_word=32'h9e3779b9 ^ SEED;
  repeat(3) @(negedge clk);rst=0;
  // Directed E local write, dirty read, S upgrade with several holders.
  offer(0,0,0,0,1);
  offer(0,1,0,32'hAABBCCDD,1);
  for(j=1;j<PORTS;j++) offer(j,0,0,0,1);
  offer(PORTS-1,1,LINE_WORDS-1,32'h1234FEDC,1);
  offer(0,0,LINE_WORDS-1,0,1);
  // Dirty victim and a normal acknowledged writeback.
  offer(0,1,4*LINE_WORDS,32'h00FEED99,1);
  offer(0,1,0,32'hABCD0123,1);
  // Reset at pending dirty eviction before it occurs.
  offer(0,1,4*LINE_WORDS,32'hDEADFACE,0);
  reset_now();
  offer(0,0,0,0,1);
  // Reset at pending miss/snoop phase.
  offer(1,0,LINE_WORDS,0,0);
  reset_now();
  // Reset after a dirty eviction writeback, before refill completes.
  offer(0,1,0,32'h75316420,1);
  offer(0,1,4*LINE_WORDS,32'h11112222,0);
  while(p_eviction>0) @(negedge clk);
  if(!pending) $fatal(1,"expected pending post-eviction");
  reset_now();
  // Fill random requests concurrently. A pending offer remains bitwise stable
  // until its ready handshake; only a completed/idle port generates a new one.
  for(j=0;j<RANDOM_CYCLES;j++) begin
   @(negedge clk);
   req=req & ~accepted_mask;
   for(k=0;k<PORTS;k++) if(!req[k] && !(pending && p_owner==k)) begin
    random_word=next_random(random_word);
    if(random_word[2:0]!=0) begin
     req[k]=1;wr[k]=random_word[4];
     word_address=random_word[10:5];
     if(random_word[12:11]==0) word_address=word_address%LINE_WORDS;
     addr[6*k+:6]=word_address;
     random_word=next_random(random_word);
     data[32*k+:32]=random_word;
    end
   end
  end
  while(req!=0 || pending) begin @(negedge clk);req=req&~accepted_mask;end
  // Exhaustive architectural readback after concurrent traffic.
  for(j=0;j<64;j++) for(k=0;k<PORTS;k++) offer(k,0,j,0,1);
  if(accepts!=completions+canceled || canceled!=3 ||
     evict_resets<1 || snoop_resets<2 || multi_offers<100 ||
     dirty_evictions<1 || dirty_reads<1 || upgrades<1 || local_e_writes<1)
   $fatal(1,"COVERAGE accepted=%0d completed=%0d canceled=%0d evict_reset=%0d snoop_reset=%0d multi=%0d dirtyev=%0d dirtyrd=%0d up=%0d localE=%0d",
      accepts,completions,canceled,evict_resets,snoop_resets,multi_offers,dirty_evictions,dirty_reads,upgrades,local_e_writes);
  $display("PASS ports=%0d words=%0d latency=%0d seed=%0d cycles=%0d accepts=%0d completes=%0d canceled=%0d multi=%0d evict=%0d dirtyread=%0d upgrade=%0d localE=%0d inv_events=%0d inv_copies=%0d hits=%0d states=%0d tags=%0d cache_words=%0d memory_words=%0d wait_checks=%0d clean_invariant_checks=%0d",
      PORTS,LINE_WORDS,BUS_CYCLES,SEED,cycles,accepts,completions,canceled,multi_offers,dirty_evictions,dirty_reads,
      upgrades,local_e_writes,inv_events,inv_copies,local_hits,state_checks,tag_checks,data_checks,memory_checks,wait_checks,invariant_checks);
  if(PORTS==8) begin
   if(max_copies!=PORTS-1 || completed_ports!={PORTS{1'b1}} ||
      written_ports!={PORTS{1'b1}} || read_ports!={PORTS{1'b1}})
    $fatal(1,"EIGHT_PORT_COVERAGE max_copies=%0d completed=%h written=%h read=%h",max_copies,completed_ports,written_ports,read_ports);
   $display("EIGHT_PORT_COVERAGE max_copies=%0d completed=%h written=%h read=%h",max_copies,completed_ports,written_ports,read_ports);
  end
  $finish;
 end
 initial begin #5000000;$fatal(1,"watchdog timeout");end
endmodule
