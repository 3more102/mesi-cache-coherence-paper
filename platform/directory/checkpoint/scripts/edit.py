def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('dir_l1.sv',[
("HOP=1, OFF=1\n","HOP=1, OFF=1,\n    // Ownership hold: 0 off, else longest probe deferral after a fill.\n    HOLD=0, ADAPT=0\n"),
("    // The probe wins unless","""    // Bounded ownership hold. A new owner may defer probes of that line for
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

    // The probe wins unless"""),
("pr_valid && !gr_valid && !(core_turn","pr_valid && !gr_valid && !defer && !(core_turn"),
("            addr<=0; value<=0; wr<=0; resp_data<=0;\n","""            addr<=0; value<=0; wr<=0; resp_data<=0;
            hold_left<=0; hold_line<=0; lost_line<=0; score<=0;
            lost<=0; deferred<=0; earned<=0;
"""),
("            if(pr_ready) core_turn<=1;\n","""            if(HOLD!=0) begin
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
"""),
])
sub('mesi_directory.sv',[
("GRAIN=1, PROTOCOL=1\n","GRAIN=1, PROTOCOL=1,\n    HOLD=0, ADAPT=0\n"),
(".HOP(HOP),.OFF(OFF)) l1(",".HOP(HOP),.OFF(OFF),.HOLD(HOLD),.ADAPT(ADAPT)) l1("),
])
sub('tb_arch.sv',[
("CHECK=1, GAPS=0\n","CHECK=1, GAPS=0,\n    HOLD=0, ADAPT=0\n"),
("mesi_directory #(P,BANKS,L,SETS,A,D,HOP,M,GRAIN,PROTO)","mesi_directory #(P,BANKS,L,SETS,A,D,HOP,M,GRAIN,PROTO,HOLD,ADAPT)"),
("    integer wl=WL, seed=SEED;","    integer wl=WL, seed=SEED, think=0;"),
("""        restart;
        if(CHECK) begin""","""        if(!$value$plusargs("think=%d",think)) think=0;
        restart;
        if(CHECK) begin"""),
("""            gap_rng=step(gap_rng);
            if(GAPS==0 || gap_rng[1:0]==0) begin""","""            gap_rng=step(gap_rng);
            // Mean think time in cycles between a response and the next offer.
            if((GAPS==0 || gap_rng[1:0]==0) &&
               (think==0 || (gap_rng>>4)%(think+1)==0)) begin"""),
(" wl=%0d seed=%0d ops="," hold=%0d adapt=%0d wl=%0d seed=%0d ops="),
("            ARCH,P,BANKS,L,SETS,HOP,M,GRAIN,PROTO,wl,seed,","            ARCH,P,BANKS,L,SETS,HOP,M,GRAIN,PROTO,HOLD,ADAPT,wl,seed,"),
('$display("ROW,%0d,','$display("ROW,%0d,%0d,%0d,%0d,'),
("BUS,HOP,M,GRAIN,PROTO,wl,seed,","BUS,HOP,M,GRAIN,PROTO,HOLD,ADAPT,wl,seed,think,"),
("""    localparam integer HB=8192;""","""    localparam integer HB=65536;"""),
("N*P*200*(HOP+M+BUS+1)","N*P*(200*(HOP+M+BUS+1)+HOLD+think)"),
])
sub('formal/l1.svh',[
("pr_valid && !gr_valid && !pr_ready)","pr_valid && !gr_valid && !pr_ready && !defer)"),
("       pr_valid && !gr_valid) assert(pr_ready);","""       pr_valid && !gr_valid && !defer) assert(pr_ready);
    // A deferral is bounded: its timer restarts only on a new fill.
    assert(hold_left<=HOLD);
    if(!$past(rst) && $past(hold_left!=0 && !gr_valid)) assert(hold_left<$past(hold_left));"""),
])
sub('formal/run.py',[
("GRAIN=1, PROTOCOL=1).items()","GRAIN=1, PROTOCOL=1,\n                        HOLD=0, ADAPT=0).items()"),
('GRAIN PROTOCOL".split()','GRAIN PROTOCOL HOLD ADAPT".split()'),
])
sub('formal/matrix.py',[
('"--PORTS 4", "--PORTS 4 --GRAIN 2",','"--HOLD 3", "--HOLD 3 --ADAPT 1 --BANKS 2",\n         "--PORTS 4", "--PORTS 4 --GRAIN 2",'),
("PROVE[:4]","PROVE[:6]"),
])
sub('verify.sh',[
("        queue ARCH=1 P=2 SETS=1","""        queue ARCH=2 P=4 BANKS=2 SETS=2 L=2 A=5 HOLD=9 WL=9 N=400 SEED=$seed GAPS=$gaps
        queue ARCH=2 P=8 BANKS=4 SETS=2 L=4 A=6 HOLD=20 ADAPT=1 HOP=2 WL=9 N=200 SEED=$seed GAPS=$gaps
        queue ARCH=1 P=2 SETS=1"""),
("done\nexport SOURCES","    queue ARCH=2 P=8 BANKS=4 SETS=16 A=9 WL=$wl N=150 HOLD=16 ADAPT=1\ndone\nexport SOURCES"),
])
