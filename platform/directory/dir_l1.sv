`timescale 1ns/1ps
// Private direct-mapped L1 for the banked directory. One outstanding miss.
// Message and transient-state contract: README.md.
module dir_l1 #(
    parameter integer SETS=4, LINE_WORDS=2, AW=6, DW=32, HOP=1, OFF=1,
    // Ownership hold: 0 off, else longest probe deferral after a fill.
    HOLD=0, ADAPT=0
)(
    input wire clk, rst,
    // Core side. Hold a request until ready. Responses cannot be stalled.
    input wire req_valid, req_write,
    input wire [AW-1:0] req_addr,
    input wire [DW-1:0] req_data,
    output wire req_ready,
    output reg resp_valid,
    output reg [DW-1:0] resp_data,
    // Request channel, held until taken by the home bank.
    output wire out_valid,
    output reg [1:0] out_type,
    output reg [AW-OFF-1:0] out_line,
    output wire [DW*LINE_WORDS-1:0] out_data,
    input wire out_taken,
    // Probe channel. The reply is combinational in the accepting cycle.
    input wire pr_valid, pr_inv,
    input wire [AW-OFF-1:0] pr_line,
    output wire pr_ready, pr_dirty, pr_held,
    output wire [DW*LINE_WORDS-1:0] pr_data,
    // Response channel. Always accepted.
    input wire gr_valid,
    input wire [2:0] gr_state,
    input wire [DW*LINE_WORDS-1:0] gr_data,
    output wire local_hit
);
    localparam [2:0] I=0,S=1,E=2,M=3;
    localparam [1:0] GETS=0,GETM=1,PUTM=2;
    localparam [1:0] READY=0,WAITPUT=1,WAITGET=2;
    localparam integer LW=DW*LINE_WORDS, SW=SETS>1 ? $clog2(SETS) : 1,
        HW=$clog2(HOP+1)+1;
    reg [2:0] state [0:SETS-1];
    reg [AW-OFF-1:0] tags [0:SETS-1];
    reg [LW-1:0] cache [0:SETS-1];
    reg [1:0] fsm;
    reg [AW-1:0] addr;
    reg [DW-1:0] value;
    reg wr;
    // Victim buffer: a dirty line in flight still answers probes.
    reg vb_valid;
    reg [AW-OFF-1:0] vb_line;
    reg [LW-1:0] vb_data;
    reg out_pending, core_turn;
    reg [HW-1:0] out_left;
    assign out_valid=out_pending && out_left==0;
    assign out_data=vb_data;

    wire [AW-OFF-1:0] rline=req_addr[AW-1:OFF], aline=addr[AW-1:OFF];
    wire [SW-1:0] rset=rline%SETS, aset=aline%SETS, pset=pr_line%SETS;
    wire [OFF:0] rword=req_addr%LINE_WORDS, aword=addr%LINE_WORDS;

    // Bounded ownership hold. A new owner may defer probes of that line for
    // HOLD cycles after its fill. A miss ends the hold, as no hit can follow.
    // With ADAPT a two-bit score gates it. Losing a line and missing on it
    // next raises the score. A deferral that earned no hit lowers it.
    localparam integer KW=$clog2(HOLD+1)+1;
    reg [KW-1:0] hold_left;
    reg [AW-OFF-1:0] hold_line, lost_line;
    reg [1:0] score;
    reg lost, deferred, earned;
    wire defer=HOLD!=0 && hold_left!=0 && hold_line==pr_line &&
        fsm==READY && (ADAPT==0 || score[1]);

    // The probe wins unless it also won the previous contested cycle.
    wire want_core=!rst && fsm==READY && req_valid;
    assign pr_ready=!rst && pr_valid && !gr_valid && !defer && !(core_turn && want_core);
    assign req_ready=want_core && !pr_ready;
    wire hit=state[rset]!=I && tags[rset]==rline;
    assign local_hit=req_ready && hit && (!req_write || state[rset]>=E);
    wire victim_dirty=!hit && state[rset]==M;

    wire pr_hit=state[pset]!=I && tags[pset]==pr_line;
    wire pr_vb=vb_valid && vb_line==pr_line;
    assign pr_held=pr_hit || pr_vb;
    assign pr_dirty=pr_vb || (pr_hit && state[pset]==M);
    assign pr_data=pr_vb ? vb_data : cache[pset];

    reg [LW-1:0] filled;
    always @* begin
        filled=gr_data;
        if(wr) filled[aword*DW+:DW]=value;
    end
    integer k;
    always @(posedge clk) begin
        resp_valid<=0;
        if(rst) begin
            fsm<=READY; vb_valid<=0; out_pending<=0; out_left<=0;
            core_turn<=0; out_type<=0; out_line<=0; vb_line<=0; vb_data<=0;
            addr<=0; value<=0; wr<=0; resp_data<=0;
            hold_left<=0; hold_line<=0; lost_line<=0; score<=0;
            lost<=0; deferred<=0; earned<=0;
            for(k=0;k<SETS;k=k+1) begin
                state[k]<=I; tags[k]<=0; cache[k]<=0;
            end
        end else begin
            if(out_pending && out_left!=0) out_left<=out_left-1'b1;
            if(out_taken) out_pending<=0;
            if(HOLD!=0) begin
                if(hold_left!=0) hold_left<=hold_left-1'b1;
                if(pr_valid && defer) begin
                    deferred<=1;
                    if(local_hit && rline==hold_line) earned<=1;
                end
                if(pr_ready && pr_line==hold_line) begin
                    lost<=pr_hit; lost_line<=pr_line;
                    if(deferred && !earned && score!=0) score<=score-1'b1;
                    deferred<=0; earned<=0;
                end
                if(req_ready && !local_hit) begin
                    hold_left<=0; lost<=0;
                    if(lost && lost_line==rline && score!=3) score<=score+1'b1;
                end
                if(gr_valid && fsm==WAITGET && gr_state!=S) begin
                    hold_left<=HOLD; hold_line<=aline;
                    deferred<=0; earned<=0;
                end
            end
            if(pr_ready) core_turn<=1;
            else if(req_ready) core_turn<=0;
            if(pr_ready) begin
                if(pr_hit) state[pset]<=pr_inv ? I : S;
                // Home now holds the data. The PUTM in flight became stale.
                if(pr_vb) vb_valid<=0;
            end
            if(local_hit) begin
                resp_valid<=1;
                resp_data<=req_write ? req_data : cache[rset][rword*DW+:DW];
                if(req_write) begin
                    state[rset]<=M;
                    cache[rset][rword*DW+:DW]<=req_data;
                end
            end else if(req_ready) begin
                addr<=req_addr; value<=req_data; wr<=req_write;
                out_pending<=1; out_left<=HOP-1;
                if(victim_dirty) begin
                    vb_valid<=1; vb_line<=tags[rset]; vb_data<=cache[rset];
                    state[rset]<=I;
                    out_type<=PUTM; out_line<=tags[rset];
                    fsm<=WAITPUT;
                end else begin
                    // Clean victims leave silently, so home sharer
                    // information is a superset of the real sharers.
                    if(!hit) state[rset]<=I;
                    out_type<=req_write ? GETM : GETS; out_line<=rline;
                    fsm<=WAITGET;
                end
            end
            if(gr_valid) begin
                if(fsm==WAITPUT) begin
                    vb_valid<=0;
                    out_pending<=1; out_left<=HOP-1;
                    out_type<=wr ? GETM : GETS; out_line<=aline;
                    fsm<=WAITGET;
                end else begin
                    state[aset]<=gr_state; tags[aset]<=aline;
                    cache[aset]<=filled;
                    resp_valid<=1;
                    resp_data<=filled[aword*DW+:DW];
                    fsm<=READY;
                end
            end
        end
    end
endmodule
