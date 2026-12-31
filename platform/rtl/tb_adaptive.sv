`timescale 1ns/1ps
module tb_adaptive #(parameter ENABLE=1, P=2, W=2, GATE=1);
    reg clk=0,rst=1;
    reg [P-1:0] valid=0,wr=0;
    reg [4*P-1:0] addr=0;
    reg [8*P-1:0] data=0;
    wire [P-1:0] ready,resp;
    wire [8*P-1:0] result;
    wire [16/W-1:0] split;
    wire own,migrating;
    adaptive_bridge #(P,4,8,W,2,2,3,GATE,ENABLE) dut(
        clk,rst,valid,wr,addr,data,ready,resp,result,split,own,migrating);
    reg [7:0] oracle [0:15];
    reg [31:0] rng=32'h7824baa3;
    integer i,p,a,n,cycles,owns,migration_cycles;
    task tick;
        begin
            #5 clk=1; #5 clk=0;
            cycles=cycles+1;
            if(own) owns=owns+1;
            if(migrating) migration_cycles=migration_cycles+1;
            if(cycles>150000) $fatal(1,"watchdog");
        end
    endtask
    task clear;
        begin
            rst=1; valid=0; tick; rst=0;
            cycles=0; owns=0; migration_cycles=0;
            for(i=0;i<16;i=i+1) oracle[i]=0;
            if(split!==0 || resp!==0) $fatal(1,"reset");
        end
    endtask
    task send;
        begin
            #1;
            if(!ready[p]) $fatal(1,"unexpected arbiter choice");
            a=addr[4*p+:4];
            if(wr[p]) oracle[a]=data[8*p+:8];
            tick;
            valid[p]=0;
            while(!resp) begin
                if(ready) $fatal(1,"observed partial state");
                tick;
            end
            if(resp!==(1<<p) || result[8*p+:8]!==oracle[a])
                $fatal(1,"response mismatch port=%d address=%d cycle=%d",p,a,cycles);
        end
    endtask
    // Keep one pending store per port. Change a payload only after acceptance.
    task alternate(input integer same);
        begin
            clear;
            wr='1; valid='1;
            for(i=0;i<P;i=i+1) begin
                addr[4*i+:4]=same ? 0 : i;
                data[8*i+:8]=i+1;
            end
            for(n=0;n<64;n=n+1) begin
                p=n%P;
                send;
                if(n==3 && !same) $display("PREFIX enable=%0d P=%0d gate=%0d stores=4 cycles=%0d ownership=%0d",ENABLE,P,GATE,cycles,owns);
                if(split[0] !== (ENABLE && !same && GATE==1 && n>=3))
                    $fatal(1,"threshold n=%0d",n);
                data[8*p+:8]=n+P+1;
                if(n+P<64) valid[p]=1;
            end
            $display("PASS enable=%0d P=%0d W=%0d gate=%0d same=%0d cycles=%0d ownership_incl_copy=%0d migration_cycles=%0d split=%0d",ENABLE,P,W,GATE,same,cycles,owns,migration_cycles,split[0]);
        end
    endtask
    task sweep;
        begin
            wr=0;
            for(i=0;i<16*P;i=i+1) begin
                p=i/16; valid=1<<p;
                addr[4*p+:4]=i%16;
                send;
            end
        end
    endtask
    initial begin
        alternate(1);
        sweep;
        alternate(0);
        sweep;
        // Random conflicting lines after migration, then read all words.
        valid='1;
        for(n=0;n<1024;n=n+1) begin
            p=n%P;
            send;
            rng=rng^(rng<<13);
            rng=rng^(rng>>17);
            rng=rng^(rng<<5);
            addr[4*p+:4]=rng[3:0];
            wr[p]=rng[4];
            data[8*p+:8]=rng[15:8];
            if(n+P<1024) valid[p]=1;
        end
        sweep;
        $display("PASS randomized=1024 final_split_mask=%h",split);
        if(ENABLE && GATE==1) begin
            clear;
            wr='1; valid='1;
            for(i=0;i<P;i=i+1) addr[4*i+:4]=i;
            while(!migrating) tick;
            repeat(3) tick;
            clear;
            sweep;
            $display("PASS reset during migration");
        end
        $finish;
    end
endmodule
