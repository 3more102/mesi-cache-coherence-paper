`timescale 1ns/1ps
// Stronger snooping control: every L1 hits independently. Only misses,
// upgrades and dirty evictions serialize on one atomic broadcast bus.
// Bus phases match mesi_scalable (direct-mapped, round robin). A miss sees
// one more cycle, spent moving from its L1 to the bus arbiter.
module mesi_snoop_parallel #(
    parameter integer PORTS=2, LINE_WORDS=2, SETS=4, AW=6, DW=32,
    BUS_CYCLES=3, MEM_CYCLES=0, PROTOCOL=1
)(
    input wire clk, rst,
    input wire [PORTS-1:0] req_valid, req_write,
    input wire [AW*PORTS-1:0] req_addr,
    input wire [DW*PORTS-1:0] req_data,
    output reg [PORTS-1:0] req_ready, resp_valid,
    output reg [DW*PORTS-1:0] resp_data,
    output wire bus_busy,
    output wire [PORTS-1:0] ev_hit, ev_useful, ev_dirty,
    output wire ev_txn, ev_evict
);
    localparam integer OFF=$clog2(LINE_WORDS), LA=AW-OFF, LW=DW*LINE_WORDS,
        NT=PORTS*SETS, NL=1<<LA, PW=$clog2(PORTS), IX=$clog2(NT),
        CW=$clog2(BUS_CYCLES+MEM_CYCLES+2)+1;
    localparam [2:0] I=0,S=1,E=2,M=3;
    localparam [1:0] IDLE=0,EVICT=1,SNOOP=2;
    reg [2:0] state [0:NT-1];
    reg [LA-1:0] tags [0:NT-1];
    reg [LW-1:0] cache [0:NT-1], mem [0:NL-1];
    // A request accepted by its L1 but needing the bus waits here.
    reg [PORTS-1:0] miss, mwr;
    reg [AW-1:0] maddr [0:PORTS-1];
    reg [DW-1:0] mdata [0:PORTS-1];
    reg [1:0] phase;
    reg [CW-1:0] left;
    reg [PW-1:0] turn, owner;
    assign bus_busy=phase!=IDLE;
    wire [AW-1:0] a=maddr[owner];
    wire [LA-1:0] line=a[AW-1:OFF];
    wire [OFF:0] word_id=a%LINE_WORDS;
    wire [IX-1:0] idx=owner*SETS+line%SETS;
    wire store=mwr[owner];
    wire held=state[idx]!=I && tags[idx]==line;
    reg [PORTS-1:0] peer, peer_dirty;
    reg [LW-1:0] refill, updated;
    integer j;
    always @* begin
        refill=held ? cache[idx] : mem[line];
        peer=0; peer_dirty=0;
        for(j=0;j<PORTS;j=j+1)
            if(j!=owner && state[j*SETS+line%SETS]!=I && tags[j*SETS+line%SETS]==line) begin
                peer[j]=1;
                if(state[j*SETS+line%SETS]==M) begin
                    peer_dirty[j]=1;
                    refill=cache[j*SETS+line%SETS];
                end
            end
        updated=refill;
        if(store) updated[word_id*DW+:DW]=mdata[owner];
    end
    wire finish=phase==SNOOP && left==1;
    reg [PW-1:0] choice;
    reg any;
    integer i,c;
    always @* begin
        choice=0; any=0; c=0;
        for(i=0;i<PORTS;i=i+1) begin
            c=(turn+i)%PORTS;
            if(!any && miss[c]) begin any=1; choice=c[PW-1:0]; end
        end
    end
    wire start=phase==IDLE && any;
    wire [LA-1:0] cline=maddr[choice][AW-1:OFF];
    wire [IX-1:0] cidx=choice*SETS+cline%SETS;
    wire cheld=state[cidx]!=I && tags[cidx]==cline;
    // Peers of the granted line are stable until finish unless they hit E->M.
    reg cpeer, cdirty;
    integer q;
    always @* begin
        cpeer=0; cdirty=0;
        for(q=0;q<PORTS;q=q+1) if(q!=choice &&
            state[q*SETS+cline%SETS]!=I && tags[q*SETS+cline%SETS]==cline) begin
            cpeer=1;
            if(state[q*SETS+cline%SETS]==M) cdirty=1;
        end
    end
    wire cmem=(!cheld && !cpeer) || (cdirty && !mwr[choice]);
    reg snoop_mem;
    // A local access waits only while the bus owns its line, from grant.
    reg [PORTS-1:0] lhit;
    integer h;
    always @* begin
        req_ready=0; lhit=0;
        for(h=0;h<PORTS;h=h+1) begin : ports
            reg [LA-1:0] rl;
            reg [IX-1:0] rx;
            rl=req_addr[AW*h+OFF+:LA];
            rx=h*SETS+rl%SETS;
            if(!rst && req_valid[h] && !miss[h] &&
               !(phase!=IDLE && rl==line) && !(start && rl==cline)) begin
                req_ready[h]=1;
                lhit[h]=state[rx]!=I && tags[rx]==rl && (!req_write[h] || state[rx]>=E);
            end
        end
    end
    assign ev_hit=lhit;
    assign ev_useful=finish ? (store ? peer : peer_dirty) : 0;
    assign ev_dirty=finish ? peer_dirty : 0;
    assign ev_txn=finish;
    assign ev_evict=phase==EVICT && left==1;
    integer k;
    always @(posedge clk) begin
        resp_valid<=0;
        if(rst) begin
            phase<=IDLE; left<=0; turn<=0; owner<=0; miss<=0; mwr<=0;
            resp_data<=0; snoop_mem<=0;
            for(k=0;k<PORTS;k=k+1) begin maddr[k]<=0; mdata[k]<=0; end
            for(k=0;k<NT;k=k+1) begin state[k]<=I; tags[k]<=0; cache[k]<=0; end
            for(k=0;k<NL;k=k+1) mem[k]<=0;
        end else begin
            for(k=0;k<PORTS;k=k+1) if(req_ready[k]) begin : accept
                reg [LA-1:0] rl;
                reg [IX-1:0] rx;
                reg [OFF:0] rw;
                rl=req_addr[AW*k+OFF+:LA];
                rx=k*SETS+rl%SETS;
                rw=req_addr[AW*k+:AW]%LINE_WORDS;
                if(lhit[k]) begin
                    resp_valid[k]<=1;
                    resp_data[DW*k+:DW]<=req_write[k] ? req_data[DW*k+:DW] : cache[rx][rw*DW+:DW];
                    if(req_write[k]) begin
                        state[rx]<=M;
                        cache[rx][rw*DW+:DW]<=req_data[DW*k+:DW];
                    end
                end else begin
                    miss[k]<=1; mwr[k]<=req_write[k];
                    maddr[k]<=req_addr[AW*k+:AW]; mdata[k]<=req_data[DW*k+:DW];
                end
            end
            if(start) begin
                owner<=choice;
                turn<=choice==PORTS-1 ? 0 : choice+1'b1;
                snoop_mem<=cmem;
                if(!cheld && state[cidx]==M) begin
                    phase<=EVICT; left<=BUS_CYCLES+MEM_CYCLES;
                end else begin
                    phase<=SNOOP; left<=BUS_CYCLES+(cmem ? MEM_CYCLES : 0);
                end
            end else if(phase!=IDLE) begin
                if(left!=1) left<=left-1'b1;
                else if(phase==EVICT) begin
                    mem[tags[idx]]<=cache[idx];
                    state[idx]<=I;
                    phase<=SNOOP; left<=BUS_CYCLES+(snoop_mem ? MEM_CYCLES : 0);
                end
            end
            if(finish) begin
                phase<=IDLE;
                miss[owner]<=0;
                resp_valid[owner]<=1;
                resp_data[DW*owner+:DW]<=updated[word_id*DW+:DW];
                if(peer_dirty!=0 && !store) mem[line]<=refill;
                for(k=0;k<PORTS;k=k+1) if(peer[k])
                    state[k*SETS+line%SETS]<=store ? I : S;
                state[idx]<=store ? M : (peer==0 && PROTOCOL!=0) ? E : S;
                if(!store && held) state[idx]<=state[idx];
                tags[idx]<=line;
                cache[idx]<=updated;
            end
        end
    end
endmodule
