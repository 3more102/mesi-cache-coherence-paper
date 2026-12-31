`timescale 1ns/1ps
// Isolated controls for policy, timing and false sharing.
module tb_policy #(parameter integer R=0, L=2, ARB=0);
    reg clk=0,rst=1,stall=0;
    reg [7:0] delay_in=0;
    reg [3:0] valid=0,wr=0;
    reg [23:0] addr=0;
    reg [31:0] data=0;
    wire [3:0] ready,resp;
    wire [31:0] result;
    wire busy,own,inv,wb,hit,fwd;
    wire [31:0] copies;
    mesi_scalable #(4,2,L,4/L,2,6,8,1,R,ARB,1) dut(
        clk,rst,valid,wr,addr,data,ready,resp,result,busy,own,inv,wb,
        hit,copies,stall,delay_in,fwd);
    integer ownerships,cycles,k;
    task step;
        begin
            #5 clk=1; #5 clk=0;
            cycles=cycles+1;
            if(own) ownerships=ownerships+1;
            if(cycles>1000) $fatal(1,"timeout");
        end
    endtask
    task reset;
        begin
            valid=0; rst=1; step; rst=0; cycles=0; ownerships=0;
        end
    endtask
    task tx(input integer p,input integer a,input reg writing,input integer value);
        begin
            addr[p*6+:6]=a;
            data[8*p+:8]=value;
            wr[p]=writing;
            valid=1<<p;
            #1;
            if(!ready[p]) $fatal(1,"not ready");
            step;
            valid=0;
            while(!resp[p]) step;
            if(result[8*p+:8]!==value[7:0]) $fatal(1,"response mismatch");
        end
    endtask
    initial begin
        reset;
        tx(0,0,1,1);
        tx(0,4,1,2);
        tx(0,0,0,1);
        tx(0,8,1,3);
        tx(0,0,0,1);
        // LRU retains the recent hit. FIFO evicts the first line.
        // The third fill uses bit 0 of the twice-advanced LFSR.
        if(hit!==(R!=1)) $fatal(1,"replacement mismatch");
        reset;
        tx(0,0,1,1);
        tx(0,4,1,2);
        tx(0,8,1,3);
        tx(0,0,0,1);
        if(hit!==(R==2)) $fatal(1,"random victim mismatch");
        reset;
        delay_in=2;
        valid=1; wr=1; data=7; addr=0;
        step; valid=0; delay_in=0;
        stall=1; repeat(3) step; stall=0;
        while(!resp) step;
        if(cycles!=9) $fatal(1,"variable delay mismatch");
        // Port 2 waits four clocks. Port 1 enters at the next grant.
        valid=1; addr=4; step;
        valid=4; repeat(2) step;
        valid=6; step;
        #1;
        if(ready!==(ARB==2 ? 4'b0100 : 4'b0010)) $fatal(1,"age mismatch");
        reset;
        tx(0,0,1,1);
        valid=3; #1;
        if(ready!==(ARB==1 ? 4'b0001 : 4'b0010)) $fatal(1,"fixed mismatch");
        reset;
        valid=1; wr=1; addr=0; delay_in=2; step;
        valid=4; repeat(4) step;
        valid=6; step; #1;
        if(ready!==(ARB>=2 ? 4'b0100 : 4'b0010)) $fatal(1,"promotion mismatch");
        delay_in=0;
        reset;
        for(k=0;k<64;k=k+1) tx(k%2,k%2,1,k);
        if(ownerships!=(L==1 ? 2 : 64)) $fatal(1,"ownership mismatch");
        $display("POLICY PASS repl=%0d arb=%0d words=%0d alternating_stores=64 ownership=%0d cycles=%0d",R,ARB,L,ownerships,cycles);
        tx(0,1,0,63);
        tx(1,0,0,62);
        $finish;
    end
endmodule
