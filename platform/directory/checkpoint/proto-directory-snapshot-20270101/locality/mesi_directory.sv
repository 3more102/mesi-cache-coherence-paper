`timescale 1ns/1ps
// 2 to 32 cores, line-interleaved home banks, full-map or coarse sharers.
module mesi_directory #(
    parameter integer PORTS=2, BANKS=1, LINE_WORDS=2, SETS=4, AW=6, DW=32,
    HOP=1, MEM_CYCLES=0, GRAIN=1, PROTOCOL=1,
    HOLD=0, GAP=0, RIDE=0, ORDERED=0, PCT=`LA_PCT
)(
    input wire clk, rst,
    input wire [PORTS-1:0] req_valid, req_write,
    input wire [AW*PORTS-1:0] req_addr,
    input wire [DW*PORTS-1:0] req_data,
    output wire [PORTS-1:0] req_ready, resp_valid,
    output wire [DW*PORTS-1:0] resp_data,
    output wire [BANKS-1:0] bank_busy,
    // Single-cycle event strobes for measurement.
    output wire [PORTS-1:0] ev_hit, ev_get, ev_put, ev_probe, ev_useful,
        ev_dirty, ev_grant, ev_ride
);
    localparam integer OFF=$clog2(LINE_WORDS), LA=AW-OFF, LW=DW*LINE_WORDS,
        BW=BANKS>1 ? $clog2(BANKS) : 1;
    wire [PORTS-1:0] ov, pready, pdirty, pheld;
    wire [2*PORTS-1:0] otype;
    wire [LA*PORTS-1:0] oline;
    wire [LW*PORTS-1:0] odata, pdata;
    wire [(OFF+1)*PORTS-1:0] oword;
    wire [DW*PORTS-1:0] ovalue;
    wire [8*PORTS-1:0] outil, putil;
    // Indexed [bank][port].
    wire [PORTS-1:0] take [0:BANKS-1], prv [0:BANKS-1], prack [0:BANKS-1],
        grv [0:BANKS-1];
    wire [BANKS-1:0] prinv, grput;
    wire [LA-1:0] prline [0:BANKS-1];
    wire [2:0] grstate [0:BANKS-1];
    wire [LW-1:0] grdata [0:BANKS-1];
    genvar p,b;
    generate
    for(b=0;b<BANKS;b=b+1) begin : g_bank
        wire [PORTS-1:0] rqv;
        for(p=0;p<PORTS;p=p+1) begin : g_sel
            assign rqv[p]=ov[p] && (oline[LA*p+:LA]%BANKS)==b;
        end
        dir_bank #(.PORTS(PORTS),.BANKS(BANKS),.LINE_WORDS(LINE_WORDS),.AW(AW),
            .DW(DW),.HOP(HOP),.MEM_CYCLES(MEM_CYCLES),.GRAIN(GRAIN),
            .PROTOCOL(PROTOCOL),.OFF(OFF),.RIDE(RIDE),.ORDERED(ORDERED),.PCT(PCT)) bank(
            .clk(clk),.rst(rst),.rq_valid(rqv),.rq_type(otype),.rq_line(oline),
            .rq_data(odata),.rq_word(oword),.rq_value(ovalue),.rq_util(outil),.pr_util(putil),.rq_take(take[b]),.pr_valid(prv[b]),
            .pr_inv(prinv[b]),.pr_line(prline[b]),.pr_ready(prack[b]),
            .pr_dirty(pdirty),.pr_data(pdata),.gr_valid(grv[b]),
            .gr_kind(grstate[b]),.gr_data(grdata[b]),.gr_put(grput[b]),
            .busy(bank_busy[b]));
    end
    for(p=0;p<PORTS;p=p+1) begin : g_core
        // Round-robin between banks probing the same core.
        reg [BW-1:0] turn, sel;
        reg any, taken, gv, gput;
        reg [2:0] gs;
        reg [LW-1:0] gd;
        integer i,c;
        always @* begin
            sel=0; any=0; taken=0; gv=0; gput=0; gs=0; gd=0; c=0;
            for(i=0;i<BANKS;i=i+1) begin
                c=(turn+i)%BANKS;
                if(!any && prv[c][p]) begin any=1; sel=c[BW-1:0]; end
                if(take[i][p]) taken=1;
                if(grv[i][p]) begin
                    gv=1; gput=grput[i]; gs=gs|grstate[i]; gd=gd|grdata[i];
                end
            end
        end
        always @(posedge clk)
            if(rst) turn<=0;
            else if(pready[p]) turn<=sel==BANKS-1 ? 0 : sel+1'b1;
        for(b=0;b<BANKS;b=b+1) begin : g_ack
            assign prack[b][p]=pready[p] && sel==b;
        end
        dir_l1 #(.SETS(SETS),.LINE_WORDS(LINE_WORDS),.AW(AW),.DW(DW),
            .HOP(HOP),.OFF(OFF),.HOLD(HOLD),.GAP(GAP),.PCT(PCT)) l1(
            .clk(clk),.rst(rst),.req_valid(req_valid[p]),
            .req_write(req_write[p]),.req_addr(req_addr[AW*p+:AW]),
            .req_data(req_data[DW*p+:DW]),.req_ready(req_ready[p]),
            .resp_valid(resp_valid[p]),.resp_data(resp_data[DW*p+:DW]),
            .out_valid(ov[p]),.out_type(otype[2*p+:2]),.out_line(oline[LA*p+:LA]),
            .out_data(odata[LW*p+:LW]),
            .out_word(oword[(OFF+1)*p+:OFF+1]),.out_value(ovalue[DW*p+:DW]),.out_util(outil[8*p+:8]),.pr_util(putil[8*p+:8]),.out_taken(taken),
            .pr_valid(any),.pr_inv(prinv[sel]),.pr_line(prline[sel]),
            .pr_ready(pready[p]),.pr_dirty(pdirty[p]),.pr_held(pheld[p]),
            .pr_data(pdata[LW*p+:LW]),.gr_valid(gv),.gr_state(gs),.gr_data(gd),
            .local_hit(ev_hit[p]));
        assign ev_get[p]=taken && !otype[2*p+1];
        assign ev_put[p]=taken && otype[2*p+1];
        assign ev_probe[p]=pready[p];
        assign ev_useful[p]=pready[p] && pheld[p];
        assign ev_dirty[p]=pready[p] && pdirty[p];
        assign ev_grant[p]=gv && !gput;
        assign ev_ride[p]=gv && !gput && gs==0;
    end
    endgenerate
endmodule
