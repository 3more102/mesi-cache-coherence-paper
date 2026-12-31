def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('dir_l1.sv',[
("                    if(!hit) state[rset]<=I;\n","""                    // An upgrade gives up its S copy too: the grant carries
                    // data, and riders may write the line before it arrives.
                    state[rset]<=I;
"""),
])
sub('dir_bank.sv',[
("""    reg [PORTS-1:0] elig, riders, ride_bit;
""","""    wire [PORTS-1:0] elig;
    reg [PORTS-1:0] riders, ride_bit;
"""),
("""    integer e;
    always @* begin
        elig=0;
        if(RIDE!=0 && kind!=PUTM)
            for(e=0;e<PORTS;e=e+1)
                elig[e]=rq_valid[e] && rq_line[(AW-OFF)*e+:AW-OFF]==line &&
                    (kind==GETM ? RIDE%2==1 && rq_type[2*e+:2]!=PUTM
                                : RIDE/2==1 && rq_type[2*e+:2]==GETS);
    end
""","""    integer e;
    genvar g;
    generate for(g=0;g<PORTS;g=g+1) begin : g_elig
        assign elig[g]=RIDE!=0 && rq_valid[g] && rq_line[(AW-OFF)*g+:AW-OFF]==line &&
            ((kind==GETM && RIDE%2==1 && rq_type[2*g+:2]!=PUTM) ||
             (kind==GETS && RIDE/2==1 && rq_type[2*g+:2]==GETS));
    end endgenerate
"""),
])
