`timescale 1ns/1ps
// Home bank: backing store, in-memory directory, one blocking transaction.
module dir_bank #(
    parameter integer PORTS=2, BANKS=1, LINE_WORDS=2, AW=6, DW=32,
    HOP=1, MEM_CYCLES=0, GRAIN=1, PROTOCOL=1, OFF=1
)(
    input wire clk, rst,
    input wire [PORTS-1:0] rq_valid,
    input wire [2*PORTS-1:0] rq_type,
    input wire [(AW-OFF)*PORTS-1:0] rq_line,
    input wire [DW*LINE_WORDS*PORTS-1:0] rq_data,
    output reg [PORTS-1:0] rq_take,
    output wire [PORTS-1:0] pr_valid,
    output reg pr_inv,
    output wire [AW-OFF-1:0] pr_line,
    input wire [PORTS-1:0] pr_ready, pr_dirty,
    input wire [DW*LINE_WORDS*PORTS-1:0] pr_data,
    output wire [PORTS-1:0] gr_valid,
    output reg [2:0] gr_state,
    output reg [DW*LINE_WORDS-1:0] gr_data,
    output wire gr_put,
    output wire busy
);
    localparam [2:0] S=1,E=2,M=3;
    localparam [1:0] GETS=0,GETM=1,PUTM=2;
    localparam [2:0] IDLE=0,LOOKUP=1,PROBE=2,ACK=3,MEMORY=4,GRANT=5,UNBLOCK=6;
    localparam integer LW=DW*LINE_WORDS, PW=$clog2(PORTS),
        NL=(1<<(AW-OFF))/BANKS, NG=(PORTS+GRAIN-1)/GRAIN,
        // One field is an owner number or a sharer map, never both.
        IW=NG>PW ? NG : PW, XW=NL>1 ? $clog2(NL) : 1,
        TW=$clog2(HOP+MEM_CYCLES+2)+1;
    reg [LW-1:0] mem [0:NL-1];
    reg [NL-1:0] owned;
    reg [IW-1:0] info [0:NL-1];
    reg [2:0] fsm;
    reg [TW-1:0] left;
    reg [PW-1:0] turn, src;
    reg [1:0] kind;
    reg [AW-OFF-1:0] line;
    reg [LW-1:0] data;
    reg [PORTS-1:0] pend;
    wire [XW-1:0] x=line/BANKS;
    assign busy=fsm!=IDLE;
    assign pr_line=line;
    assign pr_valid=fsm==PROBE && left==0 ? pend : 0;
    assign gr_valid=fsm==GRANT && left==0 ? {{(PORTS-1){1'b0}},1'b1}<<src : 0;
    assign gr_put=kind==PUTM;

    reg [PW-1:0] choice;
    reg any;
    integer i,c;
    always @* begin
        choice=0; any=0; rq_take=0; c=0;
        for(i=0;i<PORTS;i=i+1) begin
            c=(turn+i)%PORTS;
            if(!any && rq_valid[c]) begin any=1; choice=c[PW-1:0]; end
        end
        if(!rst && fsm==IDLE && any) rq_take[choice]=1;
    end

    wire is_owned=owned[x];
    wire [IW-1:0] entry=info[x];
    wire mine=is_owned && entry[PW-1:0]==src;
    wire [IW-1:0] one=1;
    wire [IW-1:0] src_bit=one<<(src/GRAIN);
    wire [IW-1:0] owner_bit=one<<(entry[PW-1:0]/GRAIN);
    reg [PORTS-1:0] targets;
    integer t;
    always @* for(t=0;t<PORTS;t=t+1)
        targets[t]=t!=src && kind!=PUTM &&
            (is_owned ? entry[PW-1:0]==t : (kind==GETM && entry[t/GRAIN]));
    reg [LW-1:0] merged;
    reg dirty_reply;
    integer d;
    always @* begin
        merged=0; dirty_reply=0;
        for(d=0;d<PORTS;d=d+1) if(pr_ready[d] && pr_dirty[d]) begin
            merged=merged|pr_data[LW*d+:LW];
            dirty_reply=1;
        end
    end
    // Memory time is charged to writebacks and to every fill not forwarded
    // from a dirty owner, plus a dirty read that also updates memory.
    task finish_data; input supplied; begin
        if(MEM_CYCLES!=0 && !(supplied && kind==GETM)) begin
            fsm<=MEMORY; left<=MEM_CYCLES-1;
        end else begin fsm<=GRANT; left<=HOP-1; end
    end endtask
    reg supplied_q;
    integer k;
    always @(posedge clk) begin
        if(rst) begin
            fsm<=IDLE; left<=0; turn<=0; src<=0; kind<=0; line<=0; data<=0;
            pend<=0; pr_inv<=0; gr_state<=0; gr_data<=0; supplied_q<=0;
            owned<=0;
            for(k=0;k<NL;k=k+1) begin mem[k]<=0; info[k]<=0; end
        end else begin
            if(left!=0) left<=left-1'b1;
            case(fsm)
                IDLE: if(|rq_take) begin
                    src<=choice;
                    turn<=choice==PORTS-1 ? 0 : choice+1'b1;
                    kind<=rq_type[2*choice+:2];
                    line<=rq_line[(AW-OFF)*choice+:AW-OFF];
                    data<=rq_data[LW*choice+:LW];
                    fsm<=LOOKUP;
                end
                LOOKUP: begin
                    pr_inv<=kind==GETM;
                    pend<=targets;
                    supplied_q<=0;
                    gr_data<=mem[x];
                    gr_state<=kind==GETM ? M : S;
                    if(kind==PUTM) begin
                        // A probe may have taken this line. Then it is stale.
                        if(mine) begin
                            mem[x]<=data; owned[x]<=0; info[x]<=0;
                        end
                        if(mine && MEM_CYCLES!=0) begin
                            fsm<=MEMORY; left<=MEM_CYCLES-1;
                        end else begin fsm<=GRANT; left<=HOP-1; end
                    end else begin
                        if(kind==GETM || mine || (!is_owned && entry==0 && PROTOCOL!=0)) begin
                            owned[x]<=1;
                            info[x]<=src;
                            if(kind==GETS) gr_state<=E;
                        end else begin
                            owned[x]<=0;
                            info[x]<=(is_owned ? owner_bit : entry)|src_bit;
                        end
                        if(targets!=0) begin fsm<=PROBE; left<=HOP-1; end
                        else finish_data(1'b0);
                    end
                end
                PROBE: if(left==0) begin
                    pend<=pend & ~pr_ready;
                    if(dirty_reply) begin
                        // A new owner inherits the dirty line.
                        if(kind==GETS) mem[x]<=merged;
                        gr_data<=merged; supplied_q<=1;
                    end
                    if((pend & ~pr_ready)==0) begin fsm<=ACK; left<=HOP-1; end
                end
                ACK: if(left==0) finish_data(supplied_q);
                MEMORY: if(left==0) begin fsm<=GRANT; left<=HOP-1; end
                GRANT: if(left==0) begin
                    // Unblock closes the grant/probe race on this line.
                    fsm<=kind==PUTM ? IDLE : UNBLOCK; left<=HOP-1;
                end
                UNBLOCK: if(left==0) fsm<=IDLE;
                default: fsm<=IDLE;
            endcase
        end
    end
endmodule
