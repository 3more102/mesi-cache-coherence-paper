`timescale 1ns/1ps
module tb_scalable #(
    parameter integer P=2, B=3, L=2, SETS=4, W=1, A=6, D=32, M=0,
    R=0, ARB=0, PROTO=1, DIFF=1, COUNT=512
);
    localparam NT=P*SETS*W, NL=(1<<A)/L;
    reg clk=0,rst=1,stall=0;
    reg [7:0] delay_in=0;
    reg [P-1:0] valid=0,wr=0;
    reg [A*P-1:0] addr=0;
    reg [D*P-1:0] data=0;
    wire [P-1:0] ready,resp;
    wire [D*P-1:0] result;
    wire busy,own,inv,wb,local_done,fwd;
    wire [31:0] copies;
    mesi_scalable #(P,B,L,SETS,W,A,D,M,R,ARB,PROTO) dut(
        clk,rst,valid,wr,addr,data,ready,resp,result,busy,own,inv,wb,
        local_done,copies,stall,delay_in,fwd);
    generate if(DIFF) begin : legacy
        wire [P-1:0] rd,rv;
        wire [D*P-1:0] out;
        wire bus,o,i,b,h;
        wire [31:0] n;
        mesi_multi #(P,B,L) original(clk,rst,valid,wr,addr,data,
            rd,rv,out,bus,o,i,b,h,n);
        always @(negedge clk)
            if({rd,rv,out,bus,o,i,b,h,n}!==
               {ready,resp,result,busy,own,inv,wb,local_done,copies})
                $fatal(1,"legacy mismatch cycle %d",cycles);
    end endgenerate

    reg [D-1:0] refmem [0:(1<<A)-1];
    integer readers [0:NL-1], owners [0:NL-1], dirty [0:NL-1];
    integer i,t,p,x,y,cycles=0,completed=0,outstanding=-1;
    integer forwards=0, evictions=0, invalidations=0, contention=0;
    integer waits [0:P-1];
    reg [D-1:0] expected;
    reg [2:0] old_state [0:NT-1];
    reg [24:0] seen=0;

    // Check every valid word against a sequential memory, including words
    // that were never requested. An O copy may coexist only with S copies.
    task inspect;
        begin
            for(i=0;i<NL;i=i+1) begin
                readers[i]=0;
                owners[i]=0;
                dirty[i]=0;
            end
            for(i=0;i<NT;i=i+1) begin
                t=dut.tags[i];
                if((^dut.state[i])===1'bx || dut.state[i]>4 ||
                   (PROTO!=2 && dut.state[i]==4) || (PROTO==0 && dut.state[i]==2))
                    $fatal(1,"illegal state");
                seen[5*old_state[i]+dut.state[i]]=1;
                old_state[i]=dut.state[i];
                if(dut.state[i]!=0) begin
                    if(t%SETS!=(i/W)%SETS) $fatal(1,"bad set");
                    if(W==2 && i%2 && dut.state[i-1]!=0 && dut.tags[i-1]==t)
                        $fatal(1,"duplicate way");
                    readers[t]=readers[t]+1;
                    if(dut.state[i]==2 || dut.state[i]==3) owners[t]=owners[t]+1;
                    if(dut.state[i]>=3) dirty[t]=dirty[t]+1;
                    for(y=0;y<L;y=y+1)
                        if(dut.cache[i][D*y+:D]!==refmem[t*L+y])
                            $fatal(1,"cache mismatch line %d cycle %d",t,cycles);
                end
            end
            for(i=0;i<NL;i=i+1) begin
                if((owners[i] && readers[i]!=1) || dirty[i]>1)
                    $fatal(1,"ownership violation");
                if(!dirty[i])
                    for(y=0;y<L;y=y+1)
                        if(dut.mem[i][D*y+:D]!==refmem[i*L+y])
                            $fatal(1,"stale clean memory");
            end
        end
    endtask

    reg [31:0] rng=32'h341c4d23;
    task advance;
        begin
            rng=rng^(rng<<13);
            rng=rng^(rng>>17);
            rng=rng^(rng<<5);
        end
    endtask
    reg [P-1:0] granted;
    reg writing;
    integer address;
    initial begin
        for(i=0;i<(1<<A);i=i+1) refmem[i]=0;
        for(i=0;i<NT;i=i+1) old_state[i]=0;
        for(i=0;i<P;i=i+1) waits[i]=0;
        #5 clk=1; #5 clk=0;
        rst=0; valid=1; wr=1; data='1;
        #5 clk=1; #5 clk=0;
        if(!busy) $fatal(1,"cold write expected");
        rst=1; valid=0;
        #5 clk=1; #5 clk=0;
        if(busy || resp || ready) $fatal(1,"reset failed");
        rst=0;
        while(completed<COUNT) begin
            cycles=cycles+1;
            if(cycles>COUNT*100) $fatal(1,"timeout");
            advance;
            stall=!DIFF && rng[3:2]==0;
            delay_in=DIFF ? 0 : rng[1:0];
            for(p=0;p<P;p=p+1) begin
                advance;
                if(!valid[p] && outstanding!=p && rng[1:0]!=0) begin
                    valid[p]=1;
                    wr[p]=rng[2];
                    addr[p*A+:A]=rng[3] ? rng[6:4] : rng[8+:A];
                    advance;
                    data[p*D+:D]=rng;
                end
            end
            #4;
            granted=ready;
            if((ready & (ready-1)) || (ready & ~valid)) $fatal(1,"bad grant");
            if(ready && (valid & (valid-1))) contention=contention+1;
            for(p=0;p<P;p=p+1) begin
                if(ready[p]) begin
                    if(outstanding!=-1) $fatal(1,"collision");
                    outstanding=p;
                    address=addr[p*A+:A];
                    writing=wr[p];
                    expected=writing ? data[p*D+:D] : refmem[address];
                end
                if(!valid[p] || ready[p]) waits[p]=0;
                else if(ready) waits[p]=waits[p]+1;
                if(ARB==0 && waits[p]>=P) $fatal(1,"RR starvation");
            end
            #1 clk=1; #4;
            if(resp) begin
                if(outstanding<0 || resp!==(1<<outstanding) ||
                   result[D*outstanding+:D]!==expected) $fatal(1,"response");
                if(writing) refmem[address]=expected;
                outstanding=-1;
                completed=completed+1;
                inspect;
            end
            if(wb && !resp) evictions=evictions+1;
            if(fwd) forwards=forwards+1;
            if(inv) invalidations=invalidations+copies;
            #1 clk=0;
            #1 valid=valid & ~granted;
        end
        if(!contention || !evictions || !forwards || !invalidations)
            $fatal(1,"missing event");
        $display("PASS P=%0d B=%0d L=%0d SETS=%0d W=%0d A=%0d D=%0d M=%0d R=%0d ARB=%0d PROTO=%0d DIFF=%0d N=%0d cycles=%0d contention=%0d dirty_evictions=%0d forwards=%0d invalidations=%0d state_pairs=%07h",
            P,B,L,SETS,W,A,D,M,R,ARB,PROTO,DIFF,completed,cycles,
            contention,evictions,forwards,invalidations,seen);
        $finish;
    end
endmodule
