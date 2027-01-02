`timescale 1ns/1ps
module tb_session_directed #(parameter RAM=0);
    localparam P=4, AW=2, DW=8;
    reg clk=0, rst=1;
    reg [P-1:0] rq_valid=0;
    reg [2*P-1:0] rq_type=0;
    reg [AW*P-1:0] rq_line=0;
    reg [DW*P-1:0] rq_data=0, rq_value=0;
    reg [P-1:0] rq_word=0;
    wire [P-1:0] rq_take, pr_valid, gr_valid;
    wire pr_inv, gr_put, busy;
    wire [AW-1:0] pr_line;
    wire [DW-1:0] gr_data;
    wire [2:0] gr_kind;
    reg [P-1:0] pr_ready=0, pr_dirty=0;
    reg [DW*P-1:0] pr_data=0;
    integer cycle, opened, read_grant;

    dir_bank #(.PORTS(P),.BANKS(1),.LINE_WORDS(1),.AW(AW),.DW(DW),
        .HOP(1),.MEM_CYCLES(0),.RIDE(3),.OFF(0),.SESSION(8),.LINGER(4),.RAM(RAM)) dut(
        .clk(clk),.rst(rst),.rq_valid(rq_valid),.rq_type(rq_type),.rq_line(rq_line),
        .rq_data(rq_data),.rq_word(rq_word),.rq_value(rq_value),.rq_take(rq_take),
        .pr_valid(pr_valid),.pr_inv(pr_inv),.pr_line(pr_line),
        .pr_ready(pr_ready),.pr_dirty(pr_dirty),.pr_data(pr_data),
        .gr_valid(gr_valid),.gr_kind(gr_kind),.gr_data(gr_data),.gr_put(gr_put),.busy(busy));

    task tick;
        begin
            #4;
            if(dut.fsm==7 && (dut.owned[dut.x] || dut.entry!=0))
                $fatal(1,"open session retains directory owner");
            if(dut.hand && rq_type[2*dut.rider+:2]!=1)
                $fatal(1,"read request used store handover");
            if(gr_valid[2]) begin
                if(gr_kind==3) $fatal(1,"GETS was granted M");
                read_grant=1;
            end
            rq_valid=rq_valid & ~rq_take;
            clk=1; #1; clk=0; #1;
        end
    endtask

    initial begin
        opened=0; read_grant=0;
        #10; clk=1; #10; clk=0; rst=0;

        // Two simultaneous stores produce a store rider and open a session.
        rq_valid=4'b0011;
        rq_type[1:0]=1; rq_type[3:2]=1;
        rq_line[AW*0+:AW]=0; rq_line[AW*1+:AW]=0;
        rq_value[DW*0+:DW]=8'h11; rq_value[DW*1+:DW]=8'h22;
        for(cycle=0;cycle<80 && !opened;cycle=cycle+1) begin
            tick();
            if(dut.fsm==7) opened=1;
        end
        if(!opened) $fatal(1,"session did not open");

        // While that line is open, queue a read to it and a different line.
        rq_valid=4'b1100;
        rq_type[2*2+:2]=0;
        rq_type[2*3+:2]=1;
        rq_line[AW*2+:AW]=0;
        rq_line[AW*3+:AW]=2;
        rq_value[DW*3+:DW]=8'h33;
        for(cycle=0;cycle<20 && !read_grant;cycle=cycle+1) tick();
        if(!read_grant) $fatal(1,"session read did not complete");
        $display("PASS session handover invariant RAM=%0d",RAM);
        $finish;
    end
endmodule
