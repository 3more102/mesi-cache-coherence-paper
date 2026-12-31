`timescale 1ns/1ps
// Serialized snooper with a finite on-chip backing store. Word addresses.
// Layout and parameter contracts are in README.md.
module mesi_scalable #(
    parameter integer PORTS=2, BUS_CYCLES=3, LINE_WORDS=2, SETS=4,
    WAYS=1, AW=6, DW=32, MEM_CYCLES=0, REPL=0, ARB=0, PROTOCOL=1
)(
    input wire clk, rst,
    input wire [PORTS-1:0] req_valid, req_write,
    input wire [AW*PORTS-1:0] req_addr,
    input wire [DW*PORTS-1:0] req_data,
    output reg [PORTS-1:0] req_ready, resp_valid,
    output reg [DW*PORTS-1:0] resp_data,
    output wire bus_busy,
    output reg ownership, invalidation, writeback, local_hit,
    output reg [31:0] invalidated_copies,
    input wire stall,
    input wire [7:0] extra_delay,
    output reg forwarded
);
    localparam integer OFF=$clog2(LINE_WORDS), LW=DW*LINE_WORDS,
        NT=PORTS*SETS*WAYS, PW=$clog2(PORTS), IX=$clog2(NT),
        NLINE=1<<(AW-OFF), CW=$clog2(BUS_CYCLES+MEM_CYCLES+256);
    localparam [2:0] I=0,S=1,E=2,M=3,O=4;
    localparam [1:0] IDLE=0,EVICT=1,SNOOP=2;
    reg [2:0] state [0:NT-1];
    reg [AW-OFF-1:0] tags [0:NT-1];
    reg [LW-1:0] cache [0:NT-1], mem [0:NLINE-1];
    reg [PORTS*SETS-1:0] victim;
    reg [15:0] lfsr;
    reg [1:0] phase;
    reg [CW-1:0] left, refill_time;
    reg [PW-1:0] turn, owner;
    reg [AW-1:0] addr;
    reg [DW-1:0] value;
    reg wr;
    assign bus_busy=phase!=IDLE;

    // Saturating waiting time, cyclic tie break. Fixed priority starts at 0.
    reg [15:0] age [0:PORTS-1];
    reg [PW-1:0] selected;
    integer scan, candidate;
    reg found;
    reg [15:0] score, best;
    always @* begin
        req_ready=0;
        selected=0;
        found=0;
        best=0;
        for(scan=0;scan<PORTS;scan=scan+1) begin
            candidate=((ARB==1 ? 0 : turn)+scan)%PORTS;
            score=ARB==2 ? age[candidate] :
                  ARB==3 ? (age[candidate]>=PORTS ? 1 : 0) : 0;
            if(req_valid[candidate] && (!found || score>best)) begin
                found=1;
                best=score;
                selected=candidate[PW-1:0];
            end
        end
        if(!rst && !bus_busy && found) req_ready[selected]=1;
    end

    // Reuse the lookup throughout the transaction. EVICT invalidates its
    // victim, so pin that way until the refill completes.
    reg [IX-1:0] saved;
    wire [PW-1:0] port_id=bus_busy ? owner : selected;
    wire [AW-1:0] a=bus_busy ? addr : req_addr[AW*selected+:AW];
    wire [DW-1:0] d=bus_busy ? value : req_data[DW*selected+:DW];
    wire store=bus_busy ? wr : req_write[selected];
    wire [AW-OFF-1:0] line=a[AW-1:OFF];
    wire [(OFF==0 ? 1 : OFF)-1:0] word_id=a%LINE_WORDS;
    wire [IX-1:0] group_id=port_id*SETS+(line%SETS);
    wire [IX-1:0] base=group_id*WAYS;
    reg [IX-1:0] idx;
    reg hit;
    integer w;
    always @* begin
        idx=base+(WAYS==1 ? 0 : REPL==2 ? lfsr[0] : victim[group_id]);
        hit=0;
        for(w=WAYS-1;w>=0;w=w-1) begin
            if(!hit && state[base+w]==I) idx=base+w;
            if(state[base+w]!=I && tags[base+w]==line) begin
                hit=1;
                idx=base+w;
            end
        end
        if(bus_busy) idx=saved;
    end
    wire local_access=hit && (!store || state[idx]==E || state[idx]==M);
    wire evict_dirty=!hit && (state[idx]==M || state[idx]==O);
    reg [NT-1:0] peer;
    reg [PW:0] copies;
    reg [LW-1:0] refill, updated;
    reg dirty_peer;
    integer j;
    always @* begin
        copies=0;
        dirty_peer=0;
        refill=mem[line];
        for(j=0;j<NT;j=j+1) begin
            peer[j]=j/(WAYS*SETS)!=port_id && (j/WAYS)%SETS==line%SETS &&
                    state[j]!=I && tags[j]==line;
            if(peer[j]) begin
                copies=copies+1'b1;
                if(!dirty_peer) refill=cache[j];
                if(state[j]==M || state[j]==O) dirty_peer=1;
            end
        end
        if(hit) refill=cache[idx];
        updated=refill;
        if(store) updated[word_id*DW+:DW]=d;
    end
    wire flush=dirty_peer && !store && PROTOCOL!=2;
    wire [CW-1:0] bus_time=BUS_CYCLES+extra_delay;
    wire [CW-1:0] snoop_time=bus_time+((!hit && copies==0) || flush ? MEM_CYCLES : 0);
    wire accept=|req_ready;
    wire finish=(accept && local_access) || (phase==SNOOP && left==1 && !stall);
    integer k;
    always @(posedge clk) begin
        resp_valid<=0;
        invalidated_copies<=0;
        local_hit<=0;
        ownership<=0;
        invalidation<=0;
        writeback<=0;
        forwarded<=0;
        if(rst) begin
            phase<=IDLE;
            turn<=0;
            left<=0;
            owner<=0;
            wr<=0;
            addr<=0;
            value<=0;
            resp_data<=0;
            saved<=0;
            refill_time<=0;
            lfsr<=16'hace1;
            victim<=0;
            for(k=0;k<PORTS;k=k+1) age[k]<=0;
            for(k=0;k<NT;k=k+1) begin
                state[k]<=I;
                tags[k]<=0;
                cache[k]<=0;
            end
            for(k=0;k<NLINE;k=k+1) mem[k]<=0;
        end else begin
            for(k=0;k<PORTS;k=k+1)
                if(!req_valid[k] || req_ready[k]) age[k]<=0;
                else if(!(&age[k])) age[k]<=age[k]+1'b1;
            if(accept) begin
                turn<=selected==PORTS-1 ? 0 : selected+1'b1;
                if(!local_access) begin
                    owner<=selected;
                    addr<=a;
                    value<=d;
                    wr<=store;
                    saved<=idx;
                    refill_time<=snoop_time;
                    left<=evict_dirty ? bus_time+MEM_CYCLES : snoop_time;
                    phase<=evict_dirty ? EVICT : SNOOP;
                end
            end else if(bus_busy && !stall) begin
                if(left!=1) left<=left-1'b1;
                else if(phase==EVICT) begin
                    mem[tags[idx]]<=cache[idx];
                    state[idx]<=I;
                    writeback<=1;
                    phase<=SNOOP;
                    left<=refill_time;
                end
            end
            if(finish) begin
                phase<=IDLE;
                resp_valid[port_id]<=1;
                resp_data[DW*port_id+:DW]<=updated[word_id*DW+:DW];
                local_hit<=!bus_busy;
                if(bus_busy) begin
                    ownership<=store;
                    invalidation<=store && copies!=0;
                    invalidated_copies<=store ? copies : 0;
                    forwarded<=!hit && copies!=0;
                    if(flush) begin
                        mem[line]<=refill;
                        writeback<=1;
                    end
                    for(k=0;k<NT;k=k+1)
                        if(peer[k]) begin
                            if(store) state[k]<=I;
                            else if(PROTOCOL==2 && (state[k]==M || state[k]==O))
                                state[k]<=O;
                            else state[k]<=S;
                        end
                end
                if(store) state[idx]<=M;
                else if(!hit) state[idx]<=copies==0 && PROTOCOL!=0 ? E : S;
                tags[idx]<=line;
                cache[idx]<=updated;
                if(WAYS==2 && (REPL!=1 || !hit)) victim[group_id]<=~idx[0];
                if(!hit) lfsr<={lfsr[14:0],lfsr[15]^lfsr[13]^lfsr[12]^lfsr[10]};
            end
        end
    end
endmodule
