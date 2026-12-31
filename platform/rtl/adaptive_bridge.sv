`timescale 1ns/1ps
// A deliberately conservative implementation of irreversible migration.
// New requests cannot observe the destination until every word has copied.
module adaptive_bridge #(
    parameter integer PORTS=2, AW=4, DW=8, WORDS=2, SETS=2,
    BUS_CYCLES=2, THRESHOLD=3, GATE=1, ENABLE=1
)(
    input wire clk,rst,
    input wire [PORTS-1:0] req_valid,req_write,
    input wire [AW*PORTS-1:0] req_addr,
    input wire [DW*PORTS-1:0] req_data,
    output reg [PORTS-1:0] req_ready,resp_valid,
    output reg [DW*PORTS-1:0] resp_data,
    output wire [(1<<AW)/WORDS-1:0] split,
    output wire ownership,
    output wire migrating
);
    localparam PW=$clog2(PORTS), OFF=$clog2(WORDS), LINES=(1<<AW)/WORDS;
    localparam IDLE=0, ISSUE=1, RESPONSE=2, CHECK=3, SRC=4,
               SRC_WAIT=5, DST=6, DST_WAIT=7, FINISH=8;
    reg [3:0] phase;
    reg [PW-1:0] turn,port_id,choice;
    reg [AW-1:0] addr;
    reg [DW-1:0] value,copy_data;
    reg store,bank;
    reg [OFF-1:0] cursor;
    reg [7:0] wait_q [0:PORTS-1];
    reg [7:0] waited;
    integer i,c;
    always @* begin
        req_ready=0;
        choice=0;
        for(i=PORTS-1;i>=0;i=i-1) begin
            c=(turn+i)%PORTS;
            if(req_valid[c]) choice=c[PW-1:0];
        end
        if(!rst && phase==IDLE && |req_valid) req_ready[choice]=1;
    end
    wire [AW-OFF-1:0] line=addr[AW-1:OFF];
    wire [AW-1:0] incoming=req_addr[AW*choice+:AW];
    wire [PORTS-1:0] selected=1'b1<<port_id;
    wire [PORTS-1:0] line_req=(phase==SRC || (phase==ISSUE && !bank)) ? selected : 0;
    wire [PORTS-1:0] word_req=(phase==DST || (phase==ISSUE && bank)) ? selected : 0;
    assign migrating=phase>=SRC && phase<=DST_WAIT;
    wire [AW-1:0] a=migrating ? {line,cursor} : addr;
    wire [DW-1:0] d=migrating ? copy_data : value;
    wire [PORTS-1:0] wr=(migrating ? phase==DST : store) ? selected : 0;
    wire [PORTS-1:0] lr,lv,sr,sv;
    wire [DW*PORTS-1:0] lo,so;
    wire lown,sown,lh,sh;
    wire [31:0] ln,sn;
    mesi_scalable #(PORTS,BUS_CYCLES,WORDS,SETS,1,AW,DW) original(
        clk,rst,line_req,wr,{PORTS{a}},{PORTS{d}},lr,lv,lo,
        ,lown,,,lh,ln,1'b0,8'd0,);
    mesi_scalable #(PORTS,BUS_CYCLES,1,SETS*WORDS,1,AW,DW) sectors(
        clk,rst,word_req,wr,{PORTS{a}},{PORTS{d}},sr,sv,so,
        ,sown,,,sh,sn,1'b0,8'd0,);
    assign ownership=lown || sown;
    wire done=bank ? sv[port_id] : lv[port_id];
    wire [LINES-1:0] detected;
    assign split=ENABLE ? detected : 0;
    sharing_monitor #(LINES,WORDS,PORTS,THRESHOLD,GATE) monitor(
        .clk(clk),.rst(rst),.valid(phase==RESPONSE && done),
        .store(store),.ownership(ownership),.line(line),
        .word_idx(addr[OFF-1:0]),.writer(port_id),
        .victims(bank ? sn[7:0] : ln[7:0]),.waited(waited),
        .traffic((bank ? sh : lh) ? 8'd0 : 8'd1),.split(detected));
    integer k;
    always @(posedge clk) begin
        resp_valid<=0;
        if(rst) begin
            turn<=0;
            phase<=IDLE;
            resp_data<=0;
            addr<=0;
            port_id<=0;
            bank<=0;
            store<=0;
            value<=0;
            cursor<=0;
            copy_data<=0;
            waited<=0;
            for(k=0;k<PORTS;k=k+1) wait_q[k]<=0;
        end else begin
            for(k=0;k<PORTS;k=k+1)
                if(!req_valid[k] || req_ready[k]) wait_q[k]<=0;
                else if(!(&wait_q[k])) wait_q[k]<=wait_q[k]+1'b1;
            case(phase)
                IDLE: if(|req_ready) begin
                    port_id<=choice;
                    turn<=choice==PORTS-1 ? 0 : choice+1'b1;
                    addr<=incoming;
                    bank<=split[incoming[AW-1:OFF]];
                    store<=req_write[choice];
                    value<=req_data[DW*choice+:DW];
                    waited<=wait_q[choice];
                    phase<=ISSUE;
                end
                ISSUE: if(|lr || |sr) phase<=RESPONSE;
                RESPONSE: if(done) begin
                    resp_data[DW*port_id+:DW]<=bank ? so[DW*port_id+:DW] : lo[DW*port_id+:DW];
                    phase<=CHECK;
                end
                CHECK: begin
                    cursor<=0;
                    phase<=(!bank && split[line]) ? SRC : FINISH;
                end
                SRC: if(|lr) phase<=SRC_WAIT;
                SRC_WAIT: if(lv[port_id]) begin
                    copy_data<=lo[DW*port_id+:DW];
                    phase<=DST;
                end
                DST: if(|sr) phase<=DST_WAIT;
                DST_WAIT: if(sv[port_id]) begin
                    cursor<=cursor+1'b1;
                    phase<=cursor==WORDS-1 ? FINISH : SRC;
                end
                FINISH: begin
                    resp_valid<=selected;
                    phase<=IDLE;
                end
                default: phase<=IDLE;
            endcase
        end
    end
endmodule
