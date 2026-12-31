def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('dir_l1.sv',[
("    output wire [DW*LINE_WORDS-1:0] out_data,\n","    output wire [DW*LINE_WORDS-1:0] out_data,\n    output wire [OFF:0] out_word,\n    output wire [DW-1:0] out_value,\n"),
("    assign out_data=vb_data;\n","    assign out_data=vb_data;\n    // A store miss carries its word, so home can complete it in passing.\n    assign out_word=aword;\n    assign out_value=value;\n"),
("""                    state[aset]<=gr_state; tags[aset]<=aline;
                    cache[aset]<=filled;
""","""                    // Grant state I completes the access without a copy.
                    if(gr_state!=I) begin
                        state[aset]<=gr_state; tags[aset]<=aline;
                        cache[aset]<=filled;
                    end
"""),
("fsm==WAITGET && gr_state!=S) begin","fsm==WAITGET && gr_state>=E) begin"),
])
s=open('dir_l1.sv').read()
# aword must be declared before use.
a="    // A store miss carries its word, so home can complete it in passing.\n    assign out_word=aword;\n    assign out_value=value;\n"
s=s.replace(a,""); b="    wire [OFF:0] rword=req_addr%LINE_WORDS, aword=addr%LINE_WORDS;\n"
assert b in s; s=s.replace(b,b+a); open('dir_l1.sv','w').write(s)
sub('dir_bank.sv',[
("HOP=1, MEM_CYCLES=0, GRAIN=1, PROTOCOL=1, OFF=1\n","HOP=1, MEM_CYCLES=0, GRAIN=1, PROTOCOL=1, OFF=1,\n    // Bit 0: waiting accesses ride on a store transaction for their line.\n    // Bit 1: waiting loads ride on a load transaction.\n    RIDE=0\n"),
("    input wire [DW*LINE_WORDS*PORTS-1:0] rq_data,\n","    input wire [DW*LINE_WORDS*PORTS-1:0] rq_data,\n    input wire [(OFF+1)*PORTS-1:0] rq_word,\n    input wire [DW*PORTS-1:0] rq_value,\n"),
("    output wire [PORTS-1:0] gr_valid,\n    output reg [2:0] gr_state,\n","    output wire [PORTS-1:0] gr_valid,\n    output wire [2:0] gr_kind,\n"),
("localparam [2:0] S=1,E=2,M=3;","localparam [2:0] I=0,S=1,E=2,M=3;"),
("    reg [PORTS-1:0] pend;\n","    reg [PORTS-1:0] pend;\n    reg [2:0] gr_state;\n"),
("    assign gr_valid=fsm==GRANT && left==0 ? {{(PORTS-1){1'b0}},1'b1}<<src : 0;\n","""
    // Riders. When the grant is due, home holds the newest data and no other
    // core has a conflicting copy. Requests already waiting here for the same
    // line complete first, one per cycle. The winner goes last. The set is
    // fixed on the first grant cycle, so the winner cannot be starved.
    reg [PORTS-1:0] elig, riders, ride_bit;
    reg [PW-1:0] rider;
    reg closed;
    integer e;
    always @* begin
        elig=0;
        if(RIDE!=0 && kind!=PUTM)
            for(e=0;e<PORTS;e=e+1)
                elig[e]=rq_valid[e] && rq_line[(AW-OFF)*e+:AW-OFF]==line &&
                    (kind==GETM ? RIDE%2==1 && rq_type[2*e+:2]!=PUTM
                                : RIDE/2==1 && rq_type[2*e+:2]==GETS);
    end
    wire [PORTS-1:0] ride_set=closed ? riders : elig;
    wire due=!rst && fsm==GRANT && left==0;
    wire riding=due && ride_set!=0;
    always @* begin
        rider=0;
        for(e=PORTS-1;e>=0;e=e-1) if(ride_set[e]) rider=e[PW-1:0];
        ride_bit=0;
        if(riding) ride_bit[rider]=1;
    end
    assign gr_valid=riding ? ride_bit : due ? {{(PORTS-1){1'b0}},1'b1}<<src : 0;
    assign gr_kind=!riding ? gr_state : kind==GETM ? I : S;
"""),
("        if(!rst && fsm==IDLE && any) rq_take[choice]=1;\n","        if(!rst && fsm==IDLE && any) rq_take[choice]=1;\n        rq_take=rq_take|ride_bit;\n"),
("gr_data<=0; supplied_q<=0;\n","gr_data<=0; supplied_q<=0;\n            closed<=0; riders<=0;\n"),
("""                GRANT: if(left==0) begin
""","""                GRANT: if(riding) begin
                    closed<=1;
                    riders<=ride_set & ~ride_bit;
                    if(kind==GETS) begin
                        // Several readers now: a sole E grant becomes S.
                        gr_state<=S;
                        owned[x]<=0;
                        info[x]<=(gr_state==E ? src_bit : entry)|(one<<(rider/GRAIN));
                    end else if(rq_type[2*rider+:2]==GETM)
                        gr_data[rq_word[(OFF+1)*rider+:OFF+1]*DW+:DW]<=rq_value[DW*rider+:DW];
                end else if(left==0) begin
                    closed<=0;
"""),
])
sub('mesi_directory.sv',[
("    HOLD=0, GAP=0\n","    HOLD=0, GAP=0, RIDE=0\n"),
("ev_dirty, ev_grant\n","ev_dirty, ev_grant, ev_ride\n"),
("    wire [LW*PORTS-1:0] odata, pdata;\n","    wire [LW*PORTS-1:0] odata, pdata;\n    wire [(OFF+1)*PORTS-1:0] oword;\n    wire [DW*PORTS-1:0] ovalue;\n"),
(".PROTOCOL(PROTOCOL),.OFF(OFF)) bank(",".PROTOCOL(PROTOCOL),.OFF(OFF),.RIDE(RIDE)) bank("),
(".rq_data(odata),",".rq_data(odata),.rq_word(oword),.rq_value(ovalue),"),
(".gr_state(grstate[b])",".gr_kind(grstate[b])"),
(".out_data(odata[LW*p+:LW]),",".out_data(odata[LW*p+:LW]),\n            .out_word(oword[(OFF+1)*p+:OFF+1]),.out_value(ovalue[DW*p+:DW]),"),
("        assign ev_grant[p]=gv && !gput;\n","        assign ev_grant[p]=gv && !gput;\n        assign ev_ride[p]=gv && !gput && gs==0;\n"),
])
sub('tb_arch.sv',[
("    HOLD=0, GAP=0\n","    HOLD=0, GAP=0, RIDE=0\n"),
("GRAIN,PROTO,HOLD,GAP)","GRAIN,PROTO,HOLD,GAP,RIDE)"),
("        wire [P-1:0] h,g,w,pr,u,d,gr;\n","        wire [P-1:0] h,g,w,pr,u,d,gr,rd;\n"),
("busy,h,g,w,pr,u,d,gr);","busy,h,g,w,pr,u,d,gr,rd);"),
])
