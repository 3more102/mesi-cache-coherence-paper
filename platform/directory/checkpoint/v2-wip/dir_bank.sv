`timescale 1ns/1ps
// Home bank: backing store, in-memory directory, one blocking transaction.
module dir_bank #(
    parameter integer PORTS=2, BANKS=1, LINE_WORDS=2, AW=6, DW=32,
    HOP=1, MEM_CYCLES=0, GRAIN=1, PROTOCOL=1, OFF=1,
    // Bit 0: waiting accesses ride on a store transaction for their line.
    // Bit 1: waiting loads ride on a load transaction.
    RIDE=0,
    // 1 reopens the bank right after the grant. That is safe only on an
    // ordered response path, which this model has. 0 waits for the unblock.
    ORDERED=0,
    // Longest line session in cycles (0: none) and longest idle time in one.
    SESSION=0, LINGER=0,
    // 1 reads the arrays through registers, as block RAM needs. Same timing.
    RAM=0
)(
    input wire clk, rst,
    input wire [PORTS-1:0] rq_valid,
    input wire [2*PORTS-1:0] rq_type,
    input wire [(AW-OFF)*PORTS-1:0] rq_line,
    input wire [DW*LINE_WORDS*PORTS-1:0] rq_data,
    input wire [(OFF+1)*PORTS-1:0] rq_word,
    input wire [DW*PORTS-1:0] rq_value,
    output reg [PORTS-1:0] rq_take,
    output wire [PORTS-1:0] pr_valid,
    output reg pr_inv,
    output wire [AW-OFF-1:0] pr_line,
    input wire [PORTS-1:0] pr_ready, pr_dirty,
    input wire [DW*LINE_WORDS*PORTS-1:0] pr_data,
    output wire [PORTS-1:0] gr_valid,
    output wire [2:0] gr_kind,
    output reg [DW*LINE_WORDS-1:0] gr_data,
    output wire gr_put,
    output wire busy
);
    localparam [2:0] I=0,S=1,E=2,M=3;
    localparam [1:0] GETS=0,GETM=1,PUTM=2;
    localparam [2:0] IDLE=0,LOOKUP=1,PROBE=2,ACK=3,MEMORY=4,GRANT=5,UNBLOCK=6,OPEN=7;
    localparam integer LW=DW*LINE_WORDS, PW=$clog2(PORTS),
        NL=(1<<(AW-OFF))/BANKS, NG=(PORTS+GRAIN-1)/GRAIN,
        // One field is an owner number or a sharer map, never both.
        IW=NG>PW ? NG : PW, XW=NL>1 ? $clog2(NL) : 1,
        TW=$clog2(HOP+MEM_CYCLES+SESSION+2)+1;
    // One read port and one write port each. See the storage options below.
    reg [LW-1:0] mem [0:NL-1];
    reg [IW-1:0] info [0:NL-1];
    reg [NL-1:0] owned;
    wire [NL-1:0] known, stored;
    wire [IW-1:0] entry;
    wire [LW-1:0] home_data;
    reg [2:0] fsm;
    reg [TW-1:0] left;
    reg [PW-1:0] turn, src;
    reg [1:0] kind;
    reg [AW-OFF-1:0] line;
    reg [LW-1:0] data;
    reg [PORTS-1:0] pend;
    reg [2:0] gr_state;
    wire [XW-1:0] x=line/BANKS;
    assign busy=fsm!=IDLE;
    assign pr_line=line;
    assign pr_valid=fsm==PROBE && left==0 ? pend : 0;

    // Riders. When the grant is due, home holds the newest data and no other
    // core has a conflicting copy. Requests already waiting here for the same
    // line complete first, one per cycle. The winner goes last. The set is
    // fixed on the first grant cycle, so the winner cannot be starved.
    wire [PORTS-1:0] elig;
    wire [PORTS-1:0] line_match;
    reg [PORTS-1:0] riders;
    wire [PORTS-1:0] ride_bit;
    reg closed;
    genvar g;
    genvar pick_core;
    genvar index_bit;
    genvar encoded_core;
    genvar match_bit;
    generate for(g=0;g<PORTS;g=g+1) begin : g_elig
        assign elig[g]=RIDE!=0 && rq_valid[g] && line_match[g] &&
            ((kind==GETM && RIDE%2==1 && rq_type[2*g+:2]!=PUTM) ||
             (kind==GETS && RIDE/2==1 && rq_type[2*g+:2]==GETS));
    end endgenerate
    // Line session. If another store rode on a store transaction, the
    // requester also completes at home and the line stays open here, without
    // copies. Arrivals are served in rounds, one access per core and round.
    reg joined;
    reg [7:0] idle;
    wire open=!rst && fsm==OPEN;
    wire [PORTS-1:0] ride_set=closed ? riders : open && left==0 ? 0 : elig;
    wire due=!rst && fsm==GRANT && left==0;
    wire riding=(due || open) && ride_set!=0;
    wire [PORTS-1:0] pick;
    wire [PORTS-1:0] pick_getm;
    generate for(pick_core=0;pick_core<PORTS;pick_core=pick_core+1) begin : g_pick
        if(pick_core==0) begin
            assign pick[pick_core]=ride_set[pick_core];
        end else begin
            assign pick[pick_core]=ride_set[pick_core] && !(|ride_set[pick_core-1:0]);
        end
        assign pick_getm[pick_core]=pick[pick_core] && rq_type[2*pick_core+:2]==GETM;
    end endgenerate
    wire selected_getm=|pick_getm;
    wire [PW-1:0] rider;
    generate for(index_bit=0;index_bit<PW;index_bit=index_bit+1) begin : g_rider_index
        wire [PORTS-1:0] encoded_bits;
        for(encoded_core=0;encoded_core<PORTS;encoded_core=encoded_core+1) begin : g_index_bit
            assign encoded_bits[encoded_core]=pick[encoded_core] & ((encoded_core >> index_bit) & 1);
        end
        assign rider[index_bit]=|encoded_bits;
    end endgenerate
    assign ride_bit=riding ? pick : 0;
    // Requests for other lines. They stop a session from starting, and end
    // one by giving the line to the last store of a round. That avoids
    // writing the array and reading it back.
    wire others=(rq_valid & ~elig)!=0;
    wire stay=due && !riding && SESSION!=0 && joined && !others;
    wire hand=open && riding && others && (ride_set & ~ride_bit)==0 && selected_getm;
    assign gr_valid=riding ? pick : due ? {{(PORTS-1){1'b0}},1'b1}<<src : 0;
    assign gr_kind=hand ? M : stay ? I : !riding ? gr_state : kind==GETM ? I : S;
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
        rq_take=rq_take|ride_bit;
    end

    generate
    if(AW-OFF>2) begin : g_line_bit2_predecode
        reg [1:0] line_bit2_oh;
        always @(posedge clk) begin
            if(rst) line_bit2_oh<=2'b01;
            else if(fsm==IDLE && |rq_take)
                line_bit2_oh<=rq_line[(AW-OFF)*choice+2] ? 2'b10 : 2'b01;
        end
`ifdef PREDECODE_FORMAL
        always @(posedge clk) begin
            if($initstate) assume(rst);
            else if(!rst) assert(line_bit2_oh==(line[2] ? 2'b10 : 2'b01));
        end
`endif
        for(g=0;g<PORTS;g=g+1) begin : g_line_match_port
            wire [AW-OFF-1:0] bit_match;
            for(match_bit=0;match_bit<AW-OFF;match_bit=match_bit+1) begin : g_line_match_bit
                if(match_bit==2) begin
                    assign bit_match[match_bit]=line_bit2_oh[rq_line[(AW-OFF)*g+match_bit]];
                end else begin
                    assign bit_match[match_bit]=rq_line[(AW-OFF)*g+match_bit]==line[match_bit];
                end
            end
            assign line_match[g]=&bit_match;
        end
    end else begin : g_line_match_binary
        for(g=0;g<PORTS;g=g+1) begin : g_line_match_port
            assign line_match[g]=rq_line[(AW-OFF)*g+:AW-OFF]==line;
        end
    end
    endgenerate

    wire is_owned=owned[x];
    wire mine=is_owned && entry[PW-1:0]==src;
    wire to_owner=kind==GETM || mine || (!is_owned && entry==0 && PROTOCOL!=0);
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
    // Write ports.
    reg info_we, mem_we;
    reg [IW-1:0] info_d;
    reg [LW-1:0] mem_d;
    wire close=open && !riding && (left==0 || idle==0 || |rq_valid);
    always @* begin
        info_we=0; info_d=0; mem_we=0; mem_d=gr_data;
        case(fsm)
            LOOKUP: if(kind==PUTM) begin
                // A probe may have taken this line. Then it is stale.
                if(mine) begin mem_we=1; mem_d=data; info_we=1; end
            end else begin
                info_we=1;
                info_d=to_owner ? src : (is_owned ? owner_bit : entry)|src_bit;
            end
            PROBE: if(left==0 && dirty_reply && kind==GETS) begin
                mem_we=1; mem_d=merged;
            end
            GRANT: if(riding && kind==GETS) begin
                info_we=1;
                info_d=(gr_state==E ? src_bit : entry)|(one<<(rider/GRAIN));
            end else if(stay) info_we=1;
            OPEN: if(hand) begin info_we=1; info_d=rider; end
                  else if(close) mem_we=1;
            default: ;
        endcase
        if(rst) begin info_we=0; mem_we=0; end
    end
    wire [AW-OFF-1:0] next_line=rq_line[(AW-OFF)*choice+:AW-OFF];
    wire [XW-1:0] rx=next_line/BANKS;
    integer k;
    generate if(RAM!=0) begin : g_ram
        // Never reset. A line reads as zero, and its directory entry as empty,
        // until the first write after reset. The bank reads while it accepts
        // a request, when it never writes. Array outputs are used in LOOKUP,
        // and later cycles use the entry just written.
        reg [LW-1:0] mem_r;
        reg [IW-1:0] info_r, now;
        reg [NL-1:0] known_r, stored_r;
        always @(posedge clk) begin
            if(mem_we) mem[x]<=mem_d;
            mem_r<=mem[rx];
        end
        always @(posedge clk) begin
            if(info_we) info[x]<=info_d;
            info_r<=info[rx];
        end
        always @(posedge clk)
            if(rst) begin known_r<=0; stored_r<=0; now<=0; end
            else begin
                if(info_we) begin now<=info_d; known_r[x]<=1; end
                if(mem_we) stored_r[x]<=1;
            end
        assign known=known_r;
        assign stored=stored_r;
        assign entry=fsm!=LOOKUP ? now : known[x] ? info_r : 0;
        assign home_data=stored[x] ? mem_r : 0;
    end else begin : g_regs
        always @(posedge clk)
            if(rst) for(k=0;k<NL;k=k+1) begin mem[k]<=0; info[k]<=0; end
            else begin
                if(mem_we) mem[x]<=mem_d;
                if(info_we) info[x]<=info_d;
            end
        assign known={NL{1'b1}};
        assign stored={NL{1'b1}};
        assign entry=info[x];
        assign home_data=mem[x];
    end endgenerate
    always @(posedge clk) begin
        if(rst) begin
            fsm<=IDLE; left<=0; turn<=0; src<=0; kind<=0; line<=0; data<=0;
            pend<=0; pr_inv<=0; gr_state<=0; gr_data<=0; supplied_q<=0;
            closed<=0; riders<=0; joined<=0; idle<=0;
            owned<=0;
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
                    supplied_q<=0; joined<=0;
                    gr_data<=home_data;
                    gr_state<=kind==GETM ? M : S;
                    if(kind==PUTM) begin
                        if(mine) owned[x]<=0;
                        if(mine && MEM_CYCLES!=0) begin
                            fsm<=MEMORY; left<=MEM_CYCLES-1;
                        end else begin fsm<=GRANT; left<=HOP-1; end
                    end else begin
                        owned[x]<=to_owner;
                        if(to_owner && kind==GETS) gr_state<=E;
                        if(targets!=0) begin fsm<=PROBE; left<=HOP-1; end
                        else finish_data(1'b0);
                    end
                end
                PROBE: if(left==0) begin
                    pend<=pend & ~pr_ready;
                    if(dirty_reply) begin
                        gr_data<=merged; supplied_q<=1;
                    end
                    if((pend & ~pr_ready)==0) begin fsm<=ACK; left<=HOP-1; end
                end
                ACK: if(left==0) finish_data(supplied_q);
                MEMORY: if(left==0) begin fsm<=GRANT; left<=HOP-1; end
                GRANT: if(riding) begin
                    closed<=1;
                    riders<=ride_set & ~ride_bit;
                    if(kind==GETS) begin
                        // Several readers now: a sole E grant becomes S.
                        gr_state<=S;
                        owned[x]<=0;
                    end else if(rq_type[2*rider+:2]==GETM) begin
                        joined<=1;
                        gr_data[rq_word[(OFF+1)*rider+:OFF+1]*DW+:DW]<=rq_value[DW*rider+:DW];
                    end
                end else if(stay) begin
                    closed<=0;
                    owned[x]<=0;
                    gr_data[rq_word[(OFF+1)*src+:OFF+1]*DW+:DW]<=rq_value[DW*src+:DW];
                    fsm<=OPEN; left<=SESSION-1; idle<=LINGER;
                end else if(left==0) begin
                    closed<=0;
                    // Unblock closes the grant/probe race on this line.
                    fsm<=kind==PUTM || ORDERED!=0 ? IDLE : UNBLOCK; left<=HOP-1;
                end
                OPEN: if(hand) begin
                    closed<=0; riders<=0;
                    owned[x]<=1;
                    fsm<=ORDERED!=0 ? IDLE : UNBLOCK; left<=HOP-1;
                end else if(riding) begin
                    riders<=ride_set & ~ride_bit;
                    closed<=(ride_set & ~ride_bit)!=0;
                    idle<=LINGER;
                    if(rq_type[2*rider+:2]==GETM)
                        gr_data[rq_word[(OFF+1)*rider+:OFF+1]*DW+:DW]<=rq_value[DW*rider+:DW];
                end else if(close) begin
                    // Whoever still waits wants another line.
                    fsm<=MEM_CYCLES!=0 ? UNBLOCK : IDLE;
                    left<=MEM_CYCLES!=0 ? MEM_CYCLES-1 : 0;
                end else idle<=idle-1'b1;
                UNBLOCK: if(left==0) fsm<=IDLE;
                default: fsm<=IDLE;
            endcase
        end
    end
endmodule
