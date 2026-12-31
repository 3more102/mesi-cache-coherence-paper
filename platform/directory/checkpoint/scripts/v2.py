import os; os.chdir('/proto/directory')
def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
s=open('/tmp/sess.py').read(); s=s[s.index("sub('dir_bank.sv'"):s.index("sub('mesi_directory.sv'")]; exec(s)
s=open('/tmp/sess2.py').read(); s=s[s.index("sub('dir_bank.sv'"):]; exec(s)
sub('mesi_directory.sv',[
("RIDE=0, ORDERED=0\n","RIDE=0, ORDERED=0,\n    SESSION=0, LINGER=0\n"),
(".ORDERED(ORDERED)) bank(",".ORDERED(ORDERED),\n            .SESSION(SESSION),.LINGER(LINGER)) bank("),
])
sub('tb_arch.sv',[
("RIDE=0, ORDERED=0\n","RIDE=0, ORDERED=0,\n    SESSION=0, LINGER=0\n"),
("HOLD,GAP,RIDE,ORDERED) dut(","HOLD,GAP,RIDE,ORDERED,\n            SESSION,LINGER) dut("),
("+2*P*HOLD)","+2*P*(HOLD+SESSION))"),
("assign info[gs*BANKS+gb]=dut.g_bank[gb].bank.info[gs];","assign info[gs*BANKS+gb]=dut.g_bank[gb].bank.known[gs] ? dut.g_bank[gb].bank.info[gs] : 0;"),
("assign mm[gs*BANKS+gb]=dut.g_bank[gb].bank.mem[gs];","assign mm[gs*BANKS+gb]=dut.g_bank[gb].bank.stored[gs] ? dut.g_bank[gb].bank.mem[gs] : 0;"),
])
# Memories: one synchronous read port and one write port each, no reset.
sub('dir_bank.sv',[
("    reg [LW-1:0] mem [0:NL-1];\n    reg [NL-1:0] owned;\n    reg [IW-1:0] info [0:NL-1];\n",
"""    // Both arrays have one synchronous read port and one write port and are
    // never reset, so they can map to RAM. A line reads as zero, and its
    // directory entry as empty, until the first write after reset.
    reg [LW-1:0] mem [0:NL-1];
    reg [IW-1:0] info [0:NL-1];
    reg [NL-1:0] owned, known, stored;
    reg [LW-1:0] mem_q;
    reg [IW-1:0] info_q, now;
"""),
("    wire [IW-1:0] entry=info[x];\n","""    // Array outputs are valid in LOOKUP. Later cycles use the entry just written.
    wire [IW-1:0] entry=fsm!=LOOKUP ? now : known[x] ? info_q : 0;
    wire [LW-1:0] home_data=stored[x] ? mem_q : 0;
"""),
("            owned<=0;\n            for(k=0;k<NL;k=k+1) begin mem[k]<=0; info[k]<=0; end\n","            owned<=0; known<=0; stored<=0; now<=0;\n"),
("    integer k;\n    always @(posedge clk) begin\n        if(rst) begin\n            fsm<=IDLE;","""    // Write ports.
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
    always @(posedge clk) begin
        if(mem_we) mem[x]<=mem_d;
        mem_q<=mem[rx];
    end
    always @(posedge clk) begin
        if(info_we) info[x]<=info_d;
        info_q<=info[rx];
    end
    always @(posedge clk) begin
        if(rst) begin
            fsm<=IDLE;"""),
("            if(left!=0) left<=left-1'b1;\n","            if(left!=0) left<=left-1'b1;\n            if(info_we) begin now<=info_d; known[x]<=1; end\n            if(mem_we) stored[x]<=1;\n"),
("                    gr_data<=mem[x];\n","                    gr_data<=home_data;\n"),
("""                        // A probe may have taken this line. Then it is stale.
                        if(mine) begin
                            mem[x]<=data; owned[x]<=0; info[x]<=0;
                        end
""","                        if(mine) owned[x]<=0;\n"),
("""                        if(kind==GETM || mine || (!is_owned && entry==0 && PROTOCOL!=0)) begin
                            owned[x]<=1;
                            info[x]<=src;
                            if(kind==GETS) gr_state<=E;
                        end else begin
                            owned[x]<=0;
                            info[x]<=(is_owned ? owner_bit : entry)|src_bit;
                        end
""","""                        owned[x]<=to_owner;
                        if(to_owner && kind==GETS) gr_state<=E;
"""),
("                        if(kind==GETS) mem[x]<=merged;\n",""),
("                        info[x]<=(gr_state==E ? src_bit : entry)|(one<<(rider/GRAIN));\n",""),
("                    owned[x]<=0; info[x]<=0;\n                    gr_data[","                    owned[x]<=0;\n                    gr_data["),
("                    owned[x]<=1; info[x]<=rider;\n","                    owned[x]<=1;\n"),
("                end else if(left==0 || idle==0 || |rq_valid) begin\n                    // Whoever still waits wants another line.\n                    mem[x]<=gr_data;\n","                end else if(close) begin\n                    // Whoever still waits wants another line.\n"),
("    wire [IW-1:0] one=1;\n","    wire to_owner=kind==GETM || mine || (!is_owned && entry==0 && PROTOCOL!=0);\n    wire [IW-1:0] one=1;\n"),
("                        // A new owner inherits the dirty line.\n",""),
])
# L1 data and tags: one write port with word enables, no reset.
sub('dir_l1.sv',[
("state[k]<=I; tags[k]<=0; cache[k]<=0;","state[k]<=I;"),
("                    cache[rset][rword*DW+:DW]<=req_data;\n",""),
("state[aset]<=gr_state; tags[aset]<=aline;\n                        cache[aset]<=filled;\n","state[aset]<=gr_state;\n"),
("    integer k;\n    always @(posedge clk) begin\n        resp_valid<=0;","""    // Tag and data arrays: one write port, never reset. State guards them.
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
        resp_valid<=0;"""),
])
