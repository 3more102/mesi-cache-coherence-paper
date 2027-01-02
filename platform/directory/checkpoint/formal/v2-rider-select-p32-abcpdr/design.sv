`timescale 1ns/1ps
// Private direct-mapped L1 for the banked directory. One outstanding miss.
// Message and transient-state contract: README.md.
module dir_l1 #(
    parameter integer SETS=4, LINE_WORDS=2, AW=6, DW=32, HOP=1, OFF=1,
    // Ownership hold: 0 off, else longest probe deferral after a fill.
    HOLD=0, GAP=0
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
    output wire [OFF:0] out_word,
    output wire [DW-1:0] out_value,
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
    output wire local_hit,
    input wire [AW-1:0] f_watch,
    output wire [2:0] f_st,
    output wire [DW-1:0] f_word,f_vbword,f_cdata,f_loadword,
    output wire f_vb,f_pending,f_commit,f_load,
    output wire [1:0] f_fsm,
    output wire fl_turn,
    output wire [15:0] fl_hold,fl_left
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
    // A store miss carries its word, so home can complete it in passing.
    assign out_word=aword;
    assign out_value=value;

    // Bounded ownership hold. A new owner defers probes of the line it just
    // filled for at most HOLD cycles, and only while its hits stay less than
    // GAP cycles apart (GAP=0 removes that test). A miss ends the hold.
    localparam integer KW=$clog2(HOLD+1)+1, GW=$clog2(GAP+1)+1;
    reg [KW-1:0] hold_left;
    reg [GW-1:0] quiet;
    reg [AW-OFF-1:0] hold_line;
    wire defer=HOLD!=0 && hold_left!=0 && hold_line==pr_line &&
        fsm==READY && (GAP==0 || quiet<GAP);

    // The probe wins unless it also won the previous contested cycle.
    wire want_core=fsm==READY && req_valid;
    wire want_probe=pr_valid && !gr_valid && !defer;
    assign pr_ready=!rst && want_probe && !(core_turn && want_core);
    assign req_ready=!rst && want_core && (core_turn || !want_probe);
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
    // Tag and data arrays: one write port, never reset. State guards them.
    wire fill=!rst && gr_valid && fsm==WAITGET && gr_state!=I;
    wire [SW-1:0] wset=fill ? aset : rset;
    integer n;
    always @(posedge clk) begin
        if(fill) tags[wset]<=aline;
        for(n=0;n<LINE_WORDS;n=n+1)
            if(fill || (local_hit && req_write && rword==n))
                cache[wset][n*DW+:DW]<=fill ? filled[n*DW+:DW] : req_data;
    end
    integer k;
    always @(posedge clk) begin
        resp_valid<=0;
        if(rst) begin
            fsm<=READY; vb_valid<=0; out_pending<=0; out_left<=0;
            core_turn<=0; out_type<=0; out_line<=0; vb_line<=0; vb_data<=0;
            addr<=0; value<=0; wr<=0; resp_data<=0;
            hold_left<=0; hold_line<=0; quiet<=0;
            for(k=0;k<SETS;k=k+1) begin
                state[k]<=I;
            end
        end else begin
            if(out_pending && out_left!=0) out_left<=out_left-1'b1;
            if(out_taken) out_pending<=0;
            if(HOLD!=0) begin
                if(hold_left!=0) hold_left<=hold_left-1'b1;
                if(local_hit && rline==hold_line) quiet<=0;
                else if(quiet<GAP) quiet<=quiet+1'b1;
                if(req_ready && !local_hit) hold_left<=0;
                if(gr_valid && fsm==WAITGET && gr_state>=E) begin
                    hold_left<=HOLD; hold_line<=aline; quiet<=0;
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
                    // An upgrade gives up its S copy too: the grant carries
                    // data, and riders may write the line before it arrives.
                    state[rset]<=I;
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
                    // Grant state I completes the access without a copy.
                    if(gr_state!=I) begin
                        state[aset]<=gr_state;
                    end
                    resp_valid<=1;
                    resp_data<=filled[aword*DW+:DW];
                    fsm<=READY;
                end
            end
        end
    end
// Inserted in dir_l1 by run.py. Structural invariants of one L1.
wire [AW-OFF-1:0] f_wl=f_watch>>OFF;
wire [SW-1:0] f_ws=f_wl%SETS;
wire [OFF:0] f_ww=f_watch%LINE_WORDS;
assign f_st=state[f_ws]!=I && tags[f_ws]==f_wl ? state[f_ws] : I;
assign f_word=cache[f_ws][f_ww*DW+:DW];
assign f_vb=vb_valid && vb_line==f_wl;
assign f_vbword=vb_data[f_ww*DW+:DW];
assign f_fsm=fsm;
assign fl_turn=core_turn; assign fl_hold=hold_left; assign fl_left=out_left;
assign f_pending=out_pending;
assign f_commit=!rst && ((local_hit && req_write && req_addr==f_watch) ||
    (gr_valid && fsm==WAITGET && wr && addr==f_watch));
assign f_cdata=local_hit ? req_data : value;
assign f_load=!rst && gr_valid && fsm==WAITGET && !wr && addr==f_watch;
assign f_loadword=filled[f_ww*DW+:DW];
reg f_started=0;
always @(posedge clk) begin
  f_started<=1;
  if(f_started) begin
    assert(fsm<=WAITGET);
    assert(out_left<HOP);
    if(fsm==READY) assert(!out_pending);
    if(vb_valid) assert(fsm==WAITPUT && vb_line==out_line);
    if(fsm==WAITPUT) begin
      assert(out_type==PUTM && state[aset]==I);
      assert(out_line%SETS==aset);
    end
    if(fsm==WAITGET) begin
      assert(out_type==(wr ? GETM : GETS) && out_line==aline);
      assert(state[aset]==I);
    end
    // Exactly one response per accepted request.
    if(!$past(rst)) assert(resp_valid==$past(local_hit || (gr_valid && fsm==WAITGET)));
    // A probe never loses two consecutive contested cycles to the core.
    if(!rst && $past(pr_valid && !gr_valid && !pr_ready && !defer) && !$past(rst) &&
       pr_valid && !gr_valid && !defer) assert(pr_ready);
    // A deferral is bounded: its timer restarts only on a new fill.
    assert(hold_left<=HOLD);
    if(pr_valid && defer) assert(hold_left!=0);
    if(!$past(rst) && $past(hold_left!=0 && !gr_valid)) assert(hold_left<$past(hold_left));
  end
end
genvar f_i;
generate for(f_i=0;f_i<SETS;f_i=f_i+1) begin : f_slot
  always @(posedge clk) if(f_started) begin
    assert(state[f_i]<=M);
    if(state[f_i]!=I) assert(tags[f_i]%SETS==f_i);
  end
end endgenerate

endmodule
`timescale 1ns/1ps
// Home bank: backing store, in-memory directory, one blocking transaction.
module dir_bank #(
    parameter integer PORTS=2, BANKS=1, LINE_WORDS=2, AW=6, DW=32,
    HOP=1, MEM_CYCLES=0, GRAIN=1, PROTOCOL=1, OFF=1, INDEX=0,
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
    output wire busy,
    input wire [AW-1:0] f_watch,
    output wire f_owned,f_sup,f_closed,
    output wire [IW-1:0] f_info,
    output wire [DW-1:0] f_memw,f_grw,f_dataw,
    output wire [AW-OFF-1:0] f_line,
    output wire [2:0] f_fsm,f_gs,
    output wire [PW-1:0] f_src,
    output wire [1:0] f_kind,
    output wire [PORTS-1:0] f_pend,f_riders,
    output wire [15:0] f_turn,f_left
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
    reg [PORTS-1:0] riders;
    wire [PORTS-1:0] ride_bit;
    reg closed;
    genvar g;
    genvar pick_core;
    genvar index_bit;
    genvar encoded_core;
    generate for(g=0;g<PORTS;g=g+1) begin : g_elig
        assign elig[g]=RIDE!=0 && rq_valid[g] && rq_line[(AW-OFF)*g+:AW-OFF]==line &&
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
    assign gr_valid=riding ? ride_bit : due ? {{(PORTS-1){1'b0}},1'b1}<<src : 0;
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
// Inserted in dir_bank by run.py.
wire [AW-OFF-1:0] f_wl=f_watch>>OFF;
wire [OFF:0] f_ww=f_watch%LINE_WORDS;
wire [XW-1:0] f_wx=f_wl/BANKS;
assign f_owned=owned[f_wx];
assign f_info=known[f_wx] ? info[f_wx] : 0;
assign f_memw=stored[f_wx] ? mem[f_wx][f_ww*DW+:DW] : 0;
assign f_grw=gr_data[f_ww*DW+:DW];
assign f_dataw=data[f_ww*DW+:DW];
assign f_line=line; assign f_fsm=fsm; assign f_src=src; assign f_kind=kind;
assign f_riders=riders; assign f_turn=turn; assign f_left=left;
assign f_pend=pend; assign f_closed=closed; assign f_gs=gr_state; assign f_sup=supplied_q;
reg f_started=0;
always @(posedge clk) begin
  f_started<=1;
  if(f_started) begin
    assert(SESSION!=0 || fsm<=UNBLOCK);
    // Array outputs and the working entry agree with the arrays.
    if(fsm==LOOKUP) assert(home_data==(stored[x] ? mem[x] : 0) &&
        entry==(known[x] ? info[x] : 0));
    if(fsm>LOOKUP && kind!=PUTM) assert(known[x] && entry==info[x]);
    if(!known[f_wx]) assert(!owned[f_wx]);
    if(fsm==OPEN) begin
      assert(kind==GETM && idle<=LINGER);
      assert(!owned[x] && entry==0);
    end
    // A handover transfers an already-exclusive line. A read is not eligible
    // for this shortcut; it must get the normal clean grant.
    if(hand) assert(rq_type[2*rider+:2]==GETM);
    if(fsm==OPEN && closed) assert(riders!=0);
    assert(turn<PORTS && src<PORTS && kind<=PUTM);
    if(fsm>=PROBE && fsm<=GRANT) assert(fsm==MEMORY ? left<MEM_CYCLES : left<HOP);
    if(fsm==OPEN) assert(left<SESSION);
    // The array write that ends a session is timed in UNBLOCK.
    if(fsm==UNBLOCK) assert(left<HOP || (SESSION!=0 && left<MEM_CYCLES));
    assert(left<=HOP+MEM_CYCLES || fsm==OPEN);
    assert((rq_take & (rq_take-1'b1))==0 && (rq_take & ~rq_valid)==0);
    if(fsm==PROBE) assert(pend!=0 && !pend[src]);
    if(fsm==PROBE || fsm==ACK || fsm==UNBLOCK) assert(kind!=PUTM);
    if(fsm>=PROBE) assert(pr_inv==(kind==GETM));
    if(fsm>=PROBE && kind==GETM) assert(gr_state==M);
    if(joined && fsm!=IDLE && fsm!=LOOKUP) assert(kind==GETM && fsm>=GRANT);
    if(fsm>=PROBE && kind==GETS) assert(gr_state==S || gr_state==E);
    if((fsm==PROBE || fsm==ACK) && kind==GETS) assert(gr_state==S);
    if(fsm!=IDLE) assert(line%BANKS==INDEX);
    if(closed) assert(((fsm==GRANT && left==0) || fsm==OPEN) && kind!=PUTM && RIDE!=0);
    // The set is fixed once the first rider is served.
    if(closed) assert(ride_set==riders);
  end
end
// Progress lemmas. Remaining work falls every cycle except while a probe
// waits for its L1. README.md composes these with the L1 lemma.
wire [2:0] f_stage=fsm==IDLE ? 0 : 3'd7-fsm;
always @(posedge clk) if(f_started && !$past(rst)) begin
  if($past(fsm)==OPEN) begin
    // A round removes one member of a fixed set each cycle. Between rounds
    // the budget or the idle count falls, so a session ends.
    if($past(riding) && fsm==OPEN) assert(riders==$past(ride_set & ~ride_bit) && closed==(riders!=0));
    if($past(riding) && fsm!=OPEN) assert($past(hand) && fsm==(ORDERED!=0 ? IDLE : UNBLOCK));
    if($past(!riding) && fsm==OPEN) assert($past(left!=0 && idle!=0 && !(|rq_valid)) && idle<$past(idle));
    if(fsm==OPEN) assert(left==($past(left)==0 ? 0 : $past(left)-1'b1));
  end else if($past(fsm!=IDLE)) begin
    if($past(left!=0) && $past(fsm)!=LOOKUP) assert(fsm==$past(fsm) && left+1'b1==$past(left));
    // Each rider cycle removes one member of a fixed set.
    else if($past(riding)) assert(fsm==GRANT && closed && $past(|(ride_set & ride_bit)) &&
        riders==$past(ride_set & ~ride_bit));
    else if($past(stay)) assert(fsm==OPEN && !closed);
    else if($past(fsm)!=PROBE) assert(f_stage<$past(f_stage));
    else assert(f_stage<$past(f_stage) || pend==$past(pend & ~pr_ready));
  end else assert(fsm==($past(|rq_valid) ? LOOKUP : IDLE));
end
genvar f_p;
generate for(f_p=0;f_p<PORTS;f_p=f_p+1) begin : f_rr
  // Grants to others while p waits here. The cyclic distance pays for them.
  reg [PW:0] bypass=0;
  wire [PW:0] dist=f_p>=turn ? f_p-turn : f_p+PORTS-turn;
  always @(posedge clk) begin
    if(rst || !rq_valid[f_p] || rq_take[f_p]) bypass<=0;
    else if(|rq_take && fsm==IDLE) bypass<=bypass+1'b1;
    if(f_started) assert(bypass+dist<PORTS);
  end
end endgenerate
generate for(f_p=0;f_p<PORTS;f_p=f_p+1) begin : f_ride
  wire same=rq_valid[f_p] && rq_line[(AW-OFF)*f_p+:AW-OFF]==line;
  wire [1:0] type_p=rq_type[2*f_p+:2];
  // Set members still wait here for this line, so no reply goes astray.
  always @(posedge clk) if(f_started && closed && riders[f_p])
    assert(same && (f_p!=src || fsm==OPEN) && (kind==GETM ? type_p!=PUTM : type_p==GETS));
  // A same-line access waiting when a store transaction starts completes
  // within that transaction, however many cores contend.
  reg owed=0;
  always @(posedge clk) begin
    if(rst || rq_take[f_p]) owed<=0;
    else if(fsm==LOOKUP) owed<=RIDE%2==1 && kind==GETM && same && type_p!=PUTM;
    if(f_started && owed) begin
      assert(fsm>=PROBE && fsm<=GRANT && kind==GETM && same && type_p!=PUTM);
      if(closed) assert(riders[f_p]);
    end
  end
end endgenerate

endmodule
`timescale 1ns/1ps
// 2 to 32 cores, line-interleaved home banks, full-map or coarse sharers.
module mesi_directory #(
    parameter integer PORTS=2, BANKS=1, LINE_WORDS=2, SETS=4, AW=6, DW=32,
    HOP=1, MEM_CYCLES=0, GRAIN=1, PROTOCOL=1,
    HOLD=0, GAP=0, RIDE=0, ORDERED=0,
    SESSION=0, LINGER=0, RAM=0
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
    // Indexed [bank][port].
    wire [PORTS-1:0] take [0:BANKS-1], prv [0:BANKS-1], prack [0:BANKS-1],
        grv [0:BANKS-1];
    wire [BANKS-1:0] prinv, grput;
    wire [LA-1:0] prline [0:BANKS-1];
    wire [2:0] grstate [0:BANKS-1];
    wire [LW-1:0] grdata [0:BANKS-1];
// Inserted in mesi_directory by run.py. One symbolic word stands for every
// word. The assertions together are closed under one-step induction.
(* anyconst *) reg [AW-1:0] f_watch;
reg [DW-1:0] f_golden;
reg f_started=0;
wire [LA-1:0] f_wl=f_watch>>OFF;
localparam integer PWF=$clog2(PORTS), NGF=(PORTS+GRAIN-1)/GRAIN, IWF=NGF>PWF ? NGF : PWF;
wire [PORTS-1:0] f_commit, f_load, f_m, f_e, f_s, f_vb, f_pending;
wire [DW*PORTS-1:0] f_cdata, f_loadword, f_word, f_vbword;
wire [3*PORTS-1:0] f_st;
wire [2*PORTS-1:0] f_fsm;
wire [BANKS-1:0] fb_owned, fb_sup, fb_closed;
wire [IWF*BANKS-1:0] fb_info;
wire [DW*BANKS-1:0] fb_memw, fb_grw, fb_dataw;
wire [3*BANKS-1:0] fb_fsm, fb_gs;
wire [PWF*BANKS-1:0] fb_src;
wire [2*BANKS-1:0] fb_kind;
wire [PORTS*BANKS-1:0] fb_pend;
wire [LA*BANKS-1:0] fb_line;
wire [PORTS-1:0] fl_turn;
wire [16*PORTS-1:0] fl_hold, fl_left;
wire [PORTS*BANKS-1:0] fb_riders;
wire [16*BANKS-1:0] fb_turn, fb_left;
    genvar p,b;
    generate
    for(b=0;b<BANKS;b=b+1) begin : g_bank
        wire [PORTS-1:0] rqv;
        for(p=0;p<PORTS;p=p+1) begin : g_sel
            assign rqv[p]=ov[p] && (oline[LA*p+:LA]%BANKS)==b;
        end
        dir_bank #(.PORTS(PORTS),.BANKS(BANKS),.LINE_WORDS(LINE_WORDS),.AW(AW),
            .DW(DW),.HOP(HOP),.MEM_CYCLES(MEM_CYCLES),.GRAIN(GRAIN),
            .PROTOCOL(PROTOCOL),.OFF(OFF),.RIDE(RIDE),.ORDERED(ORDERED),
            .SESSION(SESSION),.LINGER(LINGER),.RAM(RAM),.INDEX(b)) bank(
            .clk(clk),.rst(rst),.rq_valid(rqv),.rq_type(otype),.rq_line(oline),
            .rq_data(odata),.rq_word(oword),.rq_value(ovalue),.rq_take(take[b]),.pr_valid(prv[b]),
            .pr_inv(prinv[b]),.pr_line(prline[b]),.pr_ready(prack[b]),
            .pr_dirty(pdirty),.pr_data(pdata),.gr_valid(grv[b]),
            .gr_kind(grstate[b]),.gr_data(grdata[b]),.gr_put(grput[b]),
            .busy(bank_busy[b]),.f_watch(f_watch),.f_owned(fb_owned[b]),.f_sup(fb_sup[b]),.f_closed(fb_closed[b]),.f_info(fb_info[IWF*b+:IWF]),.f_line(fb_line[LA*b+:LA]),.f_fsm(fb_fsm[3*b+:3]),.f_gs(fb_gs[3*b+:3]),.f_src(fb_src[PWF*b+:PWF]),.f_kind(fb_kind[2*b+:2]),.f_pend(fb_pend[PORTS*b+:PORTS]),.f_riders(fb_riders[PORTS*b+:PORTS]),.f_turn(fb_turn[16*b+:16]),.f_left(fb_left[16*b+:16]),.f_memw(fb_memw[DW*b+:DW]),.f_grw(fb_grw[DW*b+:DW]),.f_dataw(fb_dataw[DW*b+:DW]));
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
            .HOP(HOP),.OFF(OFF),.HOLD(HOLD),.GAP(GAP)) l1(
            .clk(clk),.rst(rst),.req_valid(req_valid[p]),
            .req_write(req_write[p]),.req_addr(req_addr[AW*p+:AW]),
            .req_data(req_data[DW*p+:DW]),.req_ready(req_ready[p]),
            .resp_valid(resp_valid[p]),.resp_data(resp_data[DW*p+:DW]),
            .out_valid(ov[p]),.out_type(otype[2*p+:2]),.out_line(oline[LA*p+:LA]),
            .out_data(odata[LW*p+:LW]),
            .out_word(oword[(OFF+1)*p+:OFF+1]),.out_value(ovalue[DW*p+:DW]),.out_taken(taken),
            .pr_valid(any),.pr_inv(prinv[sel]),.pr_line(prline[sel]),
            .pr_ready(pready[p]),.pr_dirty(pdirty[p]),.pr_held(pheld[p]),
            .pr_data(pdata[LW*p+:LW]),.gr_valid(gv),.gr_state(gs),.gr_data(gd),
            .local_hit(ev_hit[p]),.f_watch(f_watch),.f_st(f_st[3*p+:3]),.f_fsm(f_fsm[2*p+:2]),.fl_turn(fl_turn[p]),.fl_hold(fl_hold[16*p+:16]),.fl_left(fl_left[16*p+:16]),.f_word(f_word[DW*p+:DW]),.f_vbword(f_vbword[DW*p+:DW]),.f_cdata(f_cdata[DW*p+:DW]),.f_loadword(f_loadword[DW*p+:DW]),.f_vb(f_vb[p]),.f_pending(f_pending[p]),.f_commit(f_commit[p]),.f_load(f_load[p]));
        assign ev_get[p]=taken && !otype[2*p+1];
        assign ev_put[p]=taken && otype[2*p+1];
        assign ev_probe[p]=pready[p];
        assign ev_useful[p]=pready[p] && pheld[p];
        assign ev_dirty[p]=pready[p] && pdirty[p];
        assign ev_grant[p]=gv && !gput;
        assign ev_ride[p]=gv && !gput && gs==0;
    end
    endgenerate
// Select the home of the watched line.
wire [BW-1:0] fh=f_wl%BANKS;
wire h_owned=fb_owned[fh], h_sup=fb_sup[fh], h_closed=fb_closed[fh];
wire [IWF-1:0] h_info=fb_info[IWF*fh+:IWF];
wire [DW-1:0] h_mem=fb_memw[DW*fh+:DW], h_gr=fb_grw[DW*fh+:DW], h_data=fb_dataw[DW*fh+:DW];
wire [2:0] h_fsm=fb_fsm[3*fh+:3], h_gs=fb_gs[3*fh+:3];
wire [PWF-1:0] h_src=fb_src[PWF*fh+:PWF];
wire [1:0] h_kind=fb_kind[2*fh+:2];
wire [PORTS-1:0] h_pend=fb_pend[PORTS*fh+:PORTS];
wire h_t=h_fsm!=0 && fb_line[LA*fh+:LA]==f_wl;   // transaction on this line
wire h_after=h_t && h_fsm>=2 && h_fsm<=5;         // directory already updated
wire h_get=h_after && h_kind!=2;
wire h_open=h_t && h_fsm==7;                       // line session: home has the only copy
wire f_dirty=|f_m || |f_vb;
reg [DW-1:0] f_next;
integer fi;
always @* begin
  f_next=f_golden;
  for(fi=0;fi<PORTS;fi=fi+1) if(f_commit[fi]) f_next=f_cdata[DW*fi+:DW];
end
always @(posedge clk) begin
  f_started<=1;
  assume(rst==!f_started);
  if(rst) f_golden<=0; else f_golden<=f_next;
  if(f_started) begin
    assert((f_commit & (f_commit-1'b1))==0);
    if(h_owned) assert(h_info[PWF-1:0]<PORTS);
    // Home memory is current unless a dirty copy, a forwarded store or a
    // rider's store exists. The last two live in the pending grant.
    if(!f_dirty && !(h_get && h_kind==1 && (h_sup || h_closed)) && !h_open) assert(h_mem==f_golden);
    if(h_open) assert(!h_owned && h_info==0 && !f_dirty && f_e==0 && f_s==0 && h_gr==f_golden);
    if(!h_owned) assert(!(|f_m) && !(|f_e) || (h_t && h_fsm==2));
    if(PROTOCOL==0 && h_get) assert(h_gs!=2);
    if(h_get) begin
      if(h_kind==1) assert(h_owned && h_info[PWF-1:0]==h_src);
      else if(h_gs==2) assert(h_owned && h_info[PWF-1:0]==h_src);
      else assert(!h_owned && h_info[h_src/GRAIN]);
      if(h_fsm!=2 || h_sup || !f_dirty) assert(h_gr==f_golden);
      if(h_fsm==2 && h_kind==0) assert((h_pend & (h_pend-1'b1))==0);
      if(h_sup) assert(!f_dirty && f_e==0);
    end
  end
end
genvar fp,fq,fb;
generate for(fp=0;fp<PORTS;fp=fp+1) begin : f_core
  assign f_m[fp]=f_st[3*fp+:3]==3;
  assign f_e[fp]=f_st[3*fp+:3]==2;
  assign f_s[fp]=f_st[3*fp+:3]==1;
  wire own=f_m[fp] || f_e[fp] || f_vb[fp];
  wire home=h_owned && h_info[PWF-1:0]==fp;
  wire src=h_t && h_src==fp;
  wire probed=h_t && h_fsm==2 && h_pend[fp];
  wire [BANKS-1:0] serving;
  for(fb=0;fb<BANKS;fb=fb+1) begin : f_link
    assign serving[fb]=fb_fsm[3*fb+:3]!=0 && fb_fsm[3*fb+:3]!=6 && fb_fsm[3*fb+:3]!=7 && fb_src[PWF*fb+:PWF]==fp;
    always @(posedge clk) if(f_started && serving[fb]) begin
      // A bank in service agrees with the message its requester sent.
      assert(!f_pending[fp] && f_fsm[2*fp+:2]!=0);
      assert(fb_kind[2*fb+:2]==otype[2*fp+:2] && fb_line[LA*fb+:LA]==oline[LA*fp+:LA]);
      assert((fb_kind[2*fb+:2]==2)==(f_fsm[2*fp+:2]==1));
    end
  end
  always @(posedge clk) if(f_started) begin
    // No accepted request is lost or served twice.
    assert((serving & (serving-1'b1))==0);
    assert((f_fsm[2*fp+:2]!=0 && !f_pending[fp])==(|serving));
    // Data values.
    if(f_st[3*fp+:3]!=0) assert(f_word[DW*fp+:DW]==f_golden);
    if(f_vb[fp]) assert(f_vbword[DW*fp+:DW]==f_golden);
    if(f_load[fp]) assert(f_loadword[DW*fp+:DW]==f_golden);
    if(src && h_kind==2 && h_fsm<=5 && f_vb[fp]) assert(h_data==f_golden);
    // Every owner and sharer is known at home, or its probe is outstanding.
    if(own) assert(probed || (home && !(h_get && !src)) ||
                   (src && h_kind==2 && h_after));
    if(own && src) assert(h_fsm>=6 || h_kind==2);
    if(own && src && h_kind==2 && h_after) assert(h_mem==f_golden && !h_owned);
    if(f_s[fp]) assert(probed || (!h_owned && h_info[fp/GRAIN]));
    if(f_s[fp] && h_after && h_kind==1) assert(probed);
    if(own && h_get) assert(probed);
    if(probed && h_kind==0) assert(!h_owned && h_info[fp/GRAIN]);
    // A writeback whose data was already taken must stay stale.
    if(f_fsm[2*fp+:2]==1 && oline[LA*fp+:LA]==f_wl && !f_vb[fp]) assert(!home);
    // During an exclusive grant nobody else holds the line.
    if(h_get && h_gs==2) assert(f_st[3*fp+:3]==0 && !f_vb[fp]);
    if(h_get && h_kind==0 && h_owned) assert(h_gs==2);
    // Without E, a registered owner really holds a dirty line.
    if(PROTOCOL==0) assert(!f_e[fp] && (!home || own || (src && h_get)));
    // Fills and rider replies to one core never arrive back to back. A
    // writeback reply can be followed at once by a ride at another bank.
    if(!$past(rst)) assert(!($past(g_core[fp].gv && !g_core[fp].gput) && g_core[fp].gv));
  end
  for(fq=fp+1;fq<PORTS;fq=fq+1) begin : f_pair
    wire oq=f_m[fq] || f_e[fq] || f_vb[fq];
    always @(posedge clk) if(f_started) begin
      assert(!(own && (oq || f_s[fq])));
      assert(!(oq && f_s[fp]));
    end
  end
end endgenerate
`ifdef COVERS
always @(posedge clk) if(f_started) begin
  cover(h_t && h_fsm==1 && h_kind==2 && !(h_owned && h_info[PWF-1:0]==h_src)); // stale PUTM
  cover(|(f_vb & pready) && h_t && h_fsm==2 && f_golden!=0);                 // probe hits victim buffer
  cover(h_t && h_fsm==1 && h_kind==0 && h_owned && h_info[PWF-1:0]==h_src); // silent E drop, refetch
  cover(h_get && h_kind==1 && h_sup && f_golden!=0);                        // dirty forward to writer
  if(RIDE%2==1) begin
    cover(|(ev_ride & f_commit) && h_sup);                                  // store rides on a dirty forward
    if(PORTS>2) cover(|(ev_ride & f_load) && h_closed && f_golden!=0);       // load rides after an earlier rider
  end
  if(RIDE/2==1) cover(h_get && h_kind==0 && h_closed && f_golden!=0);         // reader rides, E becomes S
  if(SESSION!=0) begin
    cover(h_open && |(ev_ride & f_commit));                                 // store served in a session
    cover(h_open && |(ev_grant & ~ev_ride) && f_golden!=0);                  // a session hands the line over
    if(MEM_CYCLES!=0) cover(h_t && h_fsm==6 && h_kind==1 && !h_owned && f_golden!=0);           // a session ends at home
  end
  if(BANKS>1) cover(&bank_busy && fb_fsm[2:0]==5 && fb_fsm[5:3]==5);          // concurrent grants
end
`endif
// End-to-end progress, inserted in mesi_directory by run.py --progress.
// f_rank bounds the cycles until an accepted miss is answered. It falls every
// cycle, so age+rank never grows. That excludes deadlock, livelock and
// starvation at once, for any traffic from the other cores.
localparam integer FR=RIDE!=0 ? PORTS-1 : 0,
  FH=HOLD!=0 ? HOLD+2 : 0, FC=5+FH,                                   // one probe at one contested L1
  FS=SESSION!=0 ? SESSION+PORTS+MEM_CYCLES : 0,   // one line session
  FT=4*HOP+FC*BANKS+MEM_CYCLES+FR+FS,             // one transaction after LOOKUP starts
  FQ=FT+PORTS*(FT+1),                          // one request, from its arrival at home
  FA=HOP-1+FQ,                                 // the same, from its issue
  FK=2*FA+1;                                   // a dirty eviction, then the miss
wire [16*PORTS*BANKS-1:0] f_wait;              // cycles until core p answers bank b
wire [16*BANKS-1:0] f_busy;                    // cycles until bank b is idle
genvar gp,gb;
generate
for(gp=0;gp<PORTS;gp=gp+1) begin : f_prog
  wire [1:0] st=f_fsm[2*gp+:2];
  wire [15:0] ct=fl_turn[gp], hold=fl_hold[16*gp+:16], oleft=fl_left[16*gp+:16];
  wire [15:0] phi=st==0 ? 2*ct+1+(hold!=0 ? hold+2 : 0) : f_pending[gp] ? (st==1 ? 1 : 2+2*ct) :
                  st==2 ? 2+2*ct+FH : 3+2*ct;
  for(gb=0;gb<BANKS;gb=gb+1) begin : f_b
    wire [15:0] d=gb>=g_core[gp].turn ? gb-g_core[gp].turn : gb+BANKS-g_core[gp].turn;
    assign f_wait[16*(gp*BANKS+gb)+:16]=FC*d+phi;
  end
  wire [BW-1:0] home=oline[LA*gp+:LA]%BANKS;
  wire [15:0] turn=fb_turn[16*home+:16];
  wire [15:0] dist=gp>=turn ? gp-turn : gp+PORTS-turn;
  wire [15:0] busy=f_busy[16*home+:16];
  wire [15:0] q=!f_pending[gp] ? busy : oleft!=0 ? oleft+FQ : busy+(dist+1)*(FT+1);
  wire [15:0] f_rank=st==1 ? q+FA+1 : q;
  reg [15:0] age=0;
  always @(posedge clk) begin
    age<=rst || st==0 ? 0 : age+1'b1;
    if(f_started) begin
      assert(phi>=1 && phi<=FC);
      if(st!=0) assert(hold==0);
      if(st!=0) assert(f_rank>=1 && age+f_rank<=FK);
      if(st!=0) assert(age<FK);
      // An idle L1 accepts an offered request within two cycles.
      if(!$past(rst) && $past(st==0 && req_valid[gp] && !req_ready[gp]))
        assert(!(st==0 && req_valid[gp] && !req_ready[gp]));
    end
  end
end
for(gb=0;gb<BANKS;gb=gb+1) begin : f_bk
  wire [2:0] s=fb_fsm[3*gb+:3];
  wire [15:0] left=fb_left[16*gb+:16];
  wire [PORTS-1:0] riders=fb_riders[PORTS*gb+:PORTS], pend=fb_pend[PORTS*gb+:PORTS];
  wire [15:0] f_peer_max_0_0 = (pend[0] ? f_wait[16*(0*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_1 = (pend[1] ? f_wait[16*(1*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_2 = (pend[2] ? f_wait[16*(2*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_3 = (pend[3] ? f_wait[16*(3*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_4 = (pend[4] ? f_wait[16*(4*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_5 = (pend[5] ? f_wait[16*(5*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_6 = (pend[6] ? f_wait[16*(6*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_7 = (pend[7] ? f_wait[16*(7*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_8 = (pend[8] ? f_wait[16*(8*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_9 = (pend[9] ? f_wait[16*(9*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_10 = (pend[10] ? f_wait[16*(10*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_11 = (pend[11] ? f_wait[16*(11*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_12 = (pend[12] ? f_wait[16*(12*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_13 = (pend[13] ? f_wait[16*(13*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_14 = (pend[14] ? f_wait[16*(14*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_15 = (pend[15] ? f_wait[16*(15*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_16 = (pend[16] ? f_wait[16*(16*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_17 = (pend[17] ? f_wait[16*(17*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_18 = (pend[18] ? f_wait[16*(18*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_19 = (pend[19] ? f_wait[16*(19*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_20 = (pend[20] ? f_wait[16*(20*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_21 = (pend[21] ? f_wait[16*(21*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_22 = (pend[22] ? f_wait[16*(22*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_23 = (pend[23] ? f_wait[16*(23*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_24 = (pend[24] ? f_wait[16*(24*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_25 = (pend[25] ? f_wait[16*(25*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_26 = (pend[26] ? f_wait[16*(26*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_27 = (pend[27] ? f_wait[16*(27*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_28 = (pend[28] ? f_wait[16*(28*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_29 = (pend[29] ? f_wait[16*(29*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_30 = (pend[30] ? f_wait[16*(30*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_0_31 = (pend[31] ? f_wait[16*(31*BANKS+gb)+:16] : 16'd0);
  wire [15:0] f_peer_max_1_0 = f_peer_max_0_0>f_peer_max_0_1 ? f_peer_max_0_0 : f_peer_max_0_1;
  wire [15:0] f_peer_max_1_1 = f_peer_max_0_2>f_peer_max_0_3 ? f_peer_max_0_2 : f_peer_max_0_3;
  wire [15:0] f_peer_max_1_2 = f_peer_max_0_4>f_peer_max_0_5 ? f_peer_max_0_4 : f_peer_max_0_5;
  wire [15:0] f_peer_max_1_3 = f_peer_max_0_6>f_peer_max_0_7 ? f_peer_max_0_6 : f_peer_max_0_7;
  wire [15:0] f_peer_max_1_4 = f_peer_max_0_8>f_peer_max_0_9 ? f_peer_max_0_8 : f_peer_max_0_9;
  wire [15:0] f_peer_max_1_5 = f_peer_max_0_10>f_peer_max_0_11 ? f_peer_max_0_10 : f_peer_max_0_11;
  wire [15:0] f_peer_max_1_6 = f_peer_max_0_12>f_peer_max_0_13 ? f_peer_max_0_12 : f_peer_max_0_13;
  wire [15:0] f_peer_max_1_7 = f_peer_max_0_14>f_peer_max_0_15 ? f_peer_max_0_14 : f_peer_max_0_15;
  wire [15:0] f_peer_max_1_8 = f_peer_max_0_16>f_peer_max_0_17 ? f_peer_max_0_16 : f_peer_max_0_17;
  wire [15:0] f_peer_max_1_9 = f_peer_max_0_18>f_peer_max_0_19 ? f_peer_max_0_18 : f_peer_max_0_19;
  wire [15:0] f_peer_max_1_10 = f_peer_max_0_20>f_peer_max_0_21 ? f_peer_max_0_20 : f_peer_max_0_21;
  wire [15:0] f_peer_max_1_11 = f_peer_max_0_22>f_peer_max_0_23 ? f_peer_max_0_22 : f_peer_max_0_23;
  wire [15:0] f_peer_max_1_12 = f_peer_max_0_24>f_peer_max_0_25 ? f_peer_max_0_24 : f_peer_max_0_25;
  wire [15:0] f_peer_max_1_13 = f_peer_max_0_26>f_peer_max_0_27 ? f_peer_max_0_26 : f_peer_max_0_27;
  wire [15:0] f_peer_max_1_14 = f_peer_max_0_28>f_peer_max_0_29 ? f_peer_max_0_28 : f_peer_max_0_29;
  wire [15:0] f_peer_max_1_15 = f_peer_max_0_30>f_peer_max_0_31 ? f_peer_max_0_30 : f_peer_max_0_31;
  wire [15:0] f_peer_max_2_0 = f_peer_max_1_0>f_peer_max_1_1 ? f_peer_max_1_0 : f_peer_max_1_1;
  wire [15:0] f_peer_max_2_1 = f_peer_max_1_2>f_peer_max_1_3 ? f_peer_max_1_2 : f_peer_max_1_3;
  wire [15:0] f_peer_max_2_2 = f_peer_max_1_4>f_peer_max_1_5 ? f_peer_max_1_4 : f_peer_max_1_5;
  wire [15:0] f_peer_max_2_3 = f_peer_max_1_6>f_peer_max_1_7 ? f_peer_max_1_6 : f_peer_max_1_7;
  wire [15:0] f_peer_max_2_4 = f_peer_max_1_8>f_peer_max_1_9 ? f_peer_max_1_8 : f_peer_max_1_9;
  wire [15:0] f_peer_max_2_5 = f_peer_max_1_10>f_peer_max_1_11 ? f_peer_max_1_10 : f_peer_max_1_11;
  wire [15:0] f_peer_max_2_6 = f_peer_max_1_12>f_peer_max_1_13 ? f_peer_max_1_12 : f_peer_max_1_13;
  wire [15:0] f_peer_max_2_7 = f_peer_max_1_14>f_peer_max_1_15 ? f_peer_max_1_14 : f_peer_max_1_15;
  wire [15:0] f_peer_max_3_0 = f_peer_max_2_0>f_peer_max_2_1 ? f_peer_max_2_0 : f_peer_max_2_1;
  wire [15:0] f_peer_max_3_1 = f_peer_max_2_2>f_peer_max_2_3 ? f_peer_max_2_2 : f_peer_max_2_3;
  wire [15:0] f_peer_max_3_2 = f_peer_max_2_4>f_peer_max_2_5 ? f_peer_max_2_4 : f_peer_max_2_5;
  wire [15:0] f_peer_max_3_3 = f_peer_max_2_6>f_peer_max_2_7 ? f_peer_max_2_6 : f_peer_max_2_7;
  wire [15:0] f_peer_max_4_0 = f_peer_max_3_0>f_peer_max_3_1 ? f_peer_max_3_0 : f_peer_max_3_1;
  wire [15:0] f_peer_max_4_1 = f_peer_max_3_2>f_peer_max_3_3 ? f_peer_max_3_2 : f_peer_max_3_3;
  wire [15:0] f_peer_max_5_0 = f_peer_max_4_0>f_peer_max_4_1 ? f_peer_max_4_0 : f_peer_max_4_1;
  wire [15:0] most;
  assign most = f_peer_max_5_0;
  reg [15:0] count;
  integer n;
  always @* begin
    count=0;
    for(n=0;n<PORTS;n=n+1) count=count+riders[n];
  end
  assign f_busy[16*gb+:16]=
    s==0 ? 0 : s==1 ? FT :
    s==2 ? (left!=0 ? left+FC*BANKS : most)+3*HOP+MEM_CYCLES+FR+FS :
    s==3 ? left+1+2*HOP+MEM_CYCLES+FR+FS :
    s==4 ? left+1+2*HOP+FR+FS :
    s==5 ? left+1+HOP+(fb_closed[gb] ? count : FR)+FS :
    s==7 ? (left!=0 ? left+PORTS : fb_closed[gb] ? count : 0)+1+HOP+MEM_CYCLES : left+1;
end
endgenerate

endmodule
