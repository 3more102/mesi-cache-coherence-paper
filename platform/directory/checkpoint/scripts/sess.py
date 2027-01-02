def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('dir_bank.sv',[
("    ORDERED=0\n","    ORDERED=0,\n    // Longest line session in cycles (0: none) and longest idle time in one.\n    SESSION=0, LINGER=0\n"),
("GRANT=5,UNBLOCK=6;","GRANT=5,UNBLOCK=6,OPEN=7;"),
("TW=$clog2(HOP+MEM_CYCLES+2)+1;","TW=$clog2(HOP+MEM_CYCLES+SESSION+2)+1;"),
("    wire [PORTS-1:0] ride_set=closed ? riders : elig;\n    wire due=!rst && fsm==GRANT && left==0;\n    wire riding=due && ride_set!=0;\n",
"""    // Line session. If another store rode on a store transaction, the
    // requester also completes at home and the line stays open here, without
    // copies. Arrivals are served in rounds, one access per core and round.
    reg joined;
    reg [7:0] idle;
    wire open=!rst && fsm==OPEN;
    wire [PORTS-1:0] ride_set=closed ? riders : open && left==0 ? 0 : elig;
    wire due=!rst && fsm==GRANT && left==0;
    wire riding=(due || open) && ride_set!=0;
    wire stay=due && !riding && SESSION!=0 && joined;
"""),
("    assign gr_kind=!riding ? gr_state :","    assign gr_kind=stay ? I : !riding ? gr_state :"),
("            closed<=0; riders<=0;\n","            closed<=0; riders<=0; joined<=0; idle<=0;\n"),
("                    supplied_q<=0;\n                    gr_data<=mem[x];\n","                    supplied_q<=0; joined<=0;\n                    gr_data<=mem[x];\n"),
("                    end else if(rq_type[2*rider+:2]==GETM)\n                        gr_data[","                    end else if(rq_type[2*rider+:2]==GETM) begin\n                        joined<=1;\n                        gr_data["),
("<=rq_value[DW*rider+:DW];\n","<=rq_value[DW*rider+:DW];\n                    end\n"),
("                end else if(left==0) begin\n                    closed<=0;\n","""                end else if(stay) begin
                    closed<=0;
                    owned[x]<=0; info[x]<=0;
                    gr_data[rq_word[(OFF+1)*src+:OFF+1]*DW+:DW]<=rq_value[DW*src+:DW];
                    fsm<=OPEN; left<=SESSION-1; idle<=LINGER;
                end else if(left==0) begin
                    closed<=0;
"""),
("                UNBLOCK: if(left==0) fsm<=IDLE;\n","""                OPEN: if(riding) begin
                    riders<=ride_set & ~ride_bit;
                    closed<=(ride_set & ~ride_bit)!=0;
                    idle<=LINGER;
                    if(rq_type[2*rider+:2]==GETM)
                        gr_data[rq_word[(OFF+1)*rider+:OFF+1]*DW+:DW]<=rq_value[DW*rider+:DW];
                end else if(left==0 || idle==0 || |rq_valid) begin
                    // Whoever still waits wants another line.
                    mem[x]<=gr_data;
                    fsm<=MEM_CYCLES!=0 ? UNBLOCK : IDLE;
                    left<=MEM_CYCLES!=0 ? MEM_CYCLES-1 : 0;
                end else idle<=idle-1'b1;
                UNBLOCK: if(left==0) fsm<=IDLE;
"""),
])
sub('mesi_directory.sv',[
("ORDERED=0\n","ORDERED=0, SESSION=`SES, LINGER=`LIN\n"),
(".ORDERED(ORDERED)) bank(",".ORDERED(ORDERED),.SESSION(SESSION),.LINGER(LINGER)) bank("),
])
