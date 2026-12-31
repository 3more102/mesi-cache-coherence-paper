`timescale 1ns/1ps
// Matched four-word-cache-line writes at controlled offered-load intervals.
module tb_paced #(
    parameter integer PORTS=4, BUS_CYCLES=3, GAP=0, MODE=0, PAIR_JITTER=0
);
    function automatic integer release_cycle(input integer idx);
        if (PAIR_JITTER && idx>0 && idx<63 && idx%2==1)
            release_cycle=idx*GAP+(GAP-1);
        else release_cycle=idx*GAP;
    endfunction
    localparam integer N=64;
    reg clk=0;
    always #5 clk=~clk;
    reg rst=1;
    reg [PORTS-1:0] req=0, wr=0;
    reg [6*PORTS-1:0] addr=0;
    reg [32*PORTS-1:0] din=0;
    wire [PORTS-1:0] ready,done;
    wire [32*PORTS-1:0] dout;
    wire busy,own,inv,wb,local_hit;
    wire [31:0] copies;
    mesi_multi #(.PORTS(PORTS),.BUS_CYCLES(BUS_CYCLES),.LINE_WORDS(4))
      dut(clk,rst,req,wr,addr,din,ready,done,dout,busy,own,inv,wb,local_hit,copies);

    function automatic integer word_for(input integer p);
        word_for=MODE ? p : 4*p;
    endfunction
    function automatic [31:0] value_for(input integer i);
        value_for=32'hace10000+i;
    endfunction
    task automatic read_expect(input integer p, input integer word, input [31:0] want);
        begin
            @(negedge clk); req[p]=1; wr[p]=0; addr[6*p+:6]=word[5:0];
            @(posedge clk); if(!ready[p]) $fatal(1,"read not accepted");
            #3; req[p]=0;
            while(!done[p]) begin @(posedge clk); #3; end
            if(dout[32*p+:32]!==want) $fatal(1,"readback mismatch: port %0d, word %0d",p,word);
        end
    endtask

    integer next_id [0:PORTS-1];
    integer offered [0:N-1], accepted [0:N-1];
    reg [PORTS-1:0] outstanding=0, fire;
    integer p,j,i,t,accept_count=0,retire_count=0,busy_before;
    integer busy_cycles=0,owners=0,invalidations=0,invalidated_copies=0,writebacks=0;
    initial begin
        repeat (3) @(negedge clk);
        rst=0;
        // Match the old saturated experiment, including initial arbiter turn.
        for(p=PORTS-1;p>=0;p=p-1) read_expect(p,word_for(p),0);
        for(p=0;p<PORTS;p=p+1) next_id[p]=(p+PORTS-1)%PORTS;

        for(t=0;retire_count<N;t=t+1) begin
            @(negedge clk);
            for(p=0;p<PORTS;p=p+1) begin
                i=next_id[p];
                if(i<N && release_cycle(i)<=t && !outstanding[p] && !req[p]) begin
                    req[p]=1; wr[p]=1; addr[6*p+:6]=word_for(p); din[32*p+:32]=value_for(i);
                    offered[i]=t;
                end
            end
            @(posedge clk); fire=req&ready; busy_before=busy;
            if($countones(fire)>1) $fatal(1,"multiple accepts");
            #3;
            busy_cycles=busy_cycles+busy_before;
            owners=owners+own; invalidations=invalidations+inv;
            invalidated_copies=invalidated_copies+copies; writebacks=writebacks+wb;
            for(p=0;p<PORTS;p=p+1) if(fire[p]) begin
                i=next_id[p];
                if(outstanding[p] || i!=accept_count) $fatal(1,"accept expected %0d, got %0d",accept_count,i);
                accept_count=accept_count+1; outstanding[p]=1; req[p]=0; accepted[i]=t;
            end
            if($countones(done)>1) $fatal(1,"multiple responses");
            for(p=0;p<PORTS;p=p+1) if(done[p]) begin
                i=next_id[p];
                if(!outstanding[p] || i!=retire_count || dout[32*p+:32]!==value_for(i))
                    $fatal(1,"bad store response for %0d",i);
                $display("ROW,%0d,%0d,%0d,%0d,%0d,%0d",i,p,release_cycle(i),offered[i],accepted[i],t);
                outstanding[p]=0; next_id[p]=i+PORTS; retire_count=retire_count+1;
            end
        end
        if(accept_count!=N || outstanding!=0 || req!=0) $fatal(1,"incomplete retirement");
        for(p=0;p<PORTS;p=p+1)
            for(j=0;j<PORTS;j=j+1) read_expect(p,word_for(j),value_for(next_id[j]-PORTS));
        $display("COUNTERS,%0d,%0d,%0d,%0d,%0d",busy_cycles,owners,invalidations,invalidated_copies,writebacks);
        $display("PASS 64 stores and %0d cross-port reads",PORTS*PORTS);
        $finish;
    end
    initial begin #200000; $fatal(1,"timeout"); end
endmodule
