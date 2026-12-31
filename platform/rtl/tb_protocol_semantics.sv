`timescale 1ns/1ps
// One identical access sequence, three independently specified state/event oracles.
module tb_protocol_semantics #(parameter integer PROTO=1);
    localparam [2:0] I=0, S=1, E=2, M=3, O=4;
    localparam MSI=(PROTO==0), MOESI=(PROTO==2);
    reg clk=0, rst=1, stall=0;
    reg [7:0] extra_delay=0;
    reg [1:0] req_valid=0, req_write=0;
    reg [5:0] req_addr=0;
    reg [15:0] req_data=0;
    wire [1:0] req_ready, resp_valid;
    wire [15:0] resp_data;
    wire bus_busy, ownership, invalidation, writeback, local_hit, forwarded;
    wire [31:0] invalidated_copies;
    mesi_scalable #(.PORTS(2),.BUS_CYCLES(2),.LINE_WORDS(2),.SETS(2),
        .AW(3),.DW(8),.MEM_CYCLES(1),.PROTOCOL(PROTO)) dut(.*);
    integer elapsed, wb, tx=0;

    task tick;
        begin
            #5 clk=1; #5 clk=0;
            elapsed=elapsed+1;
            if(writeback) wb=wb+1;
            if(elapsed>12) $fatal(1,"timeout %0d",tx);
        end
    endtask

    // Flags in order: local, ownership, forwarded, invalidation.
    task issue(input integer p, a, input reg store, input [7:0] value,
               input integer expected_cycles, expected_wb, input [3:0] flags);
        begin
            tx=tx+1; elapsed=0; wb=0;
            req_addr[3*p+:3]=a;
            req_data[8*p+:8]=store ? value : 8'h00;
            req_write[p]=store;
            req_valid=1<<p;
            #1;
            if(req_ready!==req_valid) $fatal(1,"grant %0d",tx);
            tick;
            req_valid=0;
            while(resp_valid===0) tick;
            if(resp_valid!==(2'b01<<p) || resp_data[8*p+:8]!==value || bus_busy!==0)
                $fatal(1,"response %0d",tx);
            if(elapsed!=expected_cycles || wb!=expected_wb)
                $fatal(1,"timing or writeback %0d cycles=%0d wb=%0d",tx,elapsed,wb);
            if({local_hit,ownership,forwarded,invalidation}!==flags ||
               invalidated_copies!=={31'd0,flags[0]}) $fatal(1,"events %0d",tx);
        end
    endtask

    task inspect(input [2:0] left,right, input [15:0] backing);
        begin
            if(dut.state[0]!==left || dut.state[2]!==right || dut.mem[0]!==backing)
                $fatal(1,"protocol %0d step %0d states=%d,%d memory=%h",
                    PROTO,tx,dut.state[0],dut.state[2],dut.mem[0]);
        end
    endtask

    initial begin
        elapsed=0; wb=0; tick; rst=0;
        issue(0,0,0,0,4,0,4'b0000);
        inspect(MSI ? S : E,I,0);
        // MSI requires an upgrade even in the absence of sharers.
        issue(0,0,1,8'ha5,MSI ? 3 : 1,0,MSI ? 4'b0100 : 4'b1000);
        inspect(M,I,0);
        issue(1,0,0,8'ha5,MOESI ? 3 : 4,MOESI ? 0 : 1,4'b0010);
        inspect(MOESI ? O : S,S,MOESI ? 0 : 16'h00a5);
        // Conflict on port zero evicts the O holder while S survives.
        issue(0,4,0,0,MOESI ? 7 : 4,MOESI ? 1 : 0,4'b0000);
        inspect(MSI ? S : E,S,16'h00a5);
        issue(1,0,0,8'ha5,1,0,4'b1000);
        issue(1,4,0,0,3,0,4'b0010);
        issue(0,0,0,8'ha5,4,0,4'b0000);
        // Update a neighbor, then upgrade the shared copy against O or S.
        issue(1,1,1,8'hc3,3,0,4'b0111);
        inspect(I,M,16'h00a5);
        issue(0,0,0,8'ha5,MOESI ? 3 : 4,MOESI ? 0 : 1,4'b0010);
        inspect(S,MOESI ? O : S,MOESI ? 16'h00a5 : 16'hc3a5);
        issue(0,0,1,8'h5a,3,0,4'b0101);
        inspect(M,I,MOESI ? 16'h00a5 : 16'hc3a5);
        issue(1,1,0,8'hc3,MOESI ? 3 : 4,MOESI ? 0 : 1,4'b0010);
        // The O holder itself also needs an upgrade before writing.
        issue(0,1,1,8'h0f,3,0,4'b0101);
        inspect(M,I,MOESI ? 16'h00a5 : 16'hc35a);
        issue(1,0,0,8'h5a,MOESI ? 3 : 4,MOESI ? 0 : 1,4'b0010);
        inspect(MOESI ? O : S,S,MOESI ? 16'h00a5 : 16'h0f5a);
        $display("PASS directed protocol=%0d transactions=%0d",PROTO,tx);
        $finish;
    end
endmodule
