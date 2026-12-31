import os; os.chdir('/mesi/platform/directory/locality')
def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('dir_l1.sv',[
("    HOLD=0, GAP=0\n","    HOLD=0, GAP=0,\n    // Locality-Aware baseline: utilization that earns a private copy.\n    PCT=4\n"),
("    output wire [DW-1:0] out_value,\n","    output wire [DW-1:0] out_value,\n    output wire [7:0] out_util,\n"),
("    output wire pr_ready, pr_dirty, pr_held,\n","    output wire pr_ready, pr_dirty, pr_held,\n    output wire [7:0] pr_util,\n"),
("    reg [LW-1:0] cache [0:SETS-1];\n","    reg [LW-1:0] cache [0:SETS-1];\n    // Accesses since the fill, saturating at PCT.\n    reg [7:0] util [0:SETS-1];\n    reg [7:0] vb_util;\n"),
("    assign out_data=vb_data;\n","    assign out_data=vb_data;\n    assign out_util=vb_util;\n"),
("    assign pr_data=pr_vb ? vb_data : cache[pset];\n","    assign pr_data=pr_vb ? vb_data : cache[pset];\n    // A copy that left silently has unknown use, so it reports PCT.\n    assign pr_util=pr_vb ? vb_util : pr_hit ? util[pset] : PCT;\n"),
("                state[k]<=I; tags[k]<=0; cache[k]<=0;\n","                state[k]<=I; tags[k]<=0; cache[k]<=0; util[k]<=0;\n"),
("            hold_left<=0; hold_line<=0; quiet<=0;\n","            hold_left<=0; hold_line<=0; quiet<=0; vb_util<=0;\n"),
("            if(local_hit) begin\n                resp_valid<=1;\n","            if(local_hit) begin\n                if(util[rset]<PCT) util[rset]<=util[rset]+1'b1;\n                resp_valid<=1;\n"),
("vb_data<=cache[rset];\n","vb_data<=cache[rset]; vb_util<=util[rset];\n"),
("                        cache[aset]<=filled;\n","                        cache[aset]<=filled; util[aset]<=1;\n"),
])
sub('dir_bank.sv',[
("    ORDERED=0\n","    ORDERED=0,\n    PCT=4\n"),
("    input wire [DW*PORTS-1:0] rq_value,\n","    input wire [DW*PORTS-1:0] rq_value,\n    input wire [8*PORTS-1:0] rq_util, pr_util,\n"),
("    reg [2:0] gr_state;\n","    reg [2:0] gr_state;\n    // Per line and core: remote mode and accesses made at home.\n    reg [PORTS-1:0] far [0:NL-1];\n    reg [7:0] used [0:NL*PORTS-1];\n    reg at_home;\n    integer u;\n"),
("    task finish_data; input supplied; begin\n        if(MEM_CYCLES!=0 && !(supplied && kind==GETM)) begin","    task finish_data; input supplied; input here; begin\n        if(MEM_CYCLES!=0 && !(supplied && kind==GETM && !here)) begin"),
("            closed<=0; riders<=0;\n            owned<=0;\n            for(k=0;k<NL;k=k+1) begin mem[k]<=0; info[k]<=0; end\n","            closed<=0; riders<=0; at_home<=0;\n            owned<=0;\n            for(k=0;k<NL;k=k+1) begin mem[k]<=0; info[k]<=0; far[k]<=0; end\n            for(k=0;k<NL*PORTS;k=k+1) used[k]<=0;\n"),
("                    supplied_q<=0;\n                    gr_data<=mem[x];\n                    gr_state<=kind==GETM ? M : S;\n","                    supplied_q<=0;\n                    gr_data<=mem[x];\n                    gr_state<=kind==GETM ? M : S;\n                    at_home<=stay;\n                    if(kind==GETM) for(u=0;u<PORTS;u=u+1)\n                        if(u!=src) used[x*PORTS+u]<=0;\n                    if(kind!=PUTM && far[x][src] && !mine) begin\n                        // Enough use at home earns a private copy again.\n                        if(stay) used[x*PORTS+src]<=used[x*PORTS+src]+1'b1;\n                        else begin far[x][src]<=0; used[x*PORTS+src]<=0; end\n                    end\n"),
("                            mem[x]<=data; owned[x]<=0; info[x]<=0;\n","                            mem[x]<=data; owned[x]<=0; info[x]<=0;\n                            far[x][src]<=rq_util[8*src+:8]+used[x*PORTS+src]<PCT;\n"),
("                    end else begin\n                        if(kind==GETM || mine ||","                    end else begin\n                        if(stay) begin\n                            gr_state<=I;\n                            owned[x]<=0;\n                            info[x]<=kind==GETM ? 0 : is_owned ? owner_bit : entry;\n                        end else if(kind==GETM || mine ||"),
("                        else finish_data(1'b0);\n","                        else finish_data(1'b0,stay);\n"),
("                PROBE: if(left==0) begin\n","                PROBE: if(left==0) begin\n                    if(kind==GETM) for(u=0;u<PORTS;u=u+1)\n                        if(pr_ready[u]) far[x][u]<=pr_util[8*u+:8]+used[x*PORTS+u]<PCT;\n"),
("                ACK: if(left==0) finish_data(supplied_q);\n","                ACK: if(left==0) finish_data(supplied_q,at_home);\n"),
("                    closed<=0;\n                    // Unblock","                    closed<=0;\n                    // A store served at home updates memory here.\n                    if(at_home && kind==GETM) begin\n                        mem[x]<=gr_data;\n                        mem[x][rq_word[(OFF+1)*src+:OFF+1]*DW+:DW]<=rq_value[DW*src+:DW];\n                    end\n                    // Unblock"),
("    wire mine=is_owned && entry[PW-1:0]==src;\n","    wire mine=is_owned && entry[PW-1:0]==src;\n    // This access is the PCT-th or earlier use at home since the last reset.\n    wire stay=kind!=PUTM && far[x][src] && !mine && used[x*PORTS+src]+1<PCT;\n"),
("    assign gr_put=kind==PUTM;\n","    assign gr_put=kind==PUTM;\n    initial if(RIDE!=0) $fatal(1,\"the locality baseline does not ride\");\n"),
])
sub('mesi_directory.sv',[
("    HOLD=0, GAP=0, RIDE=0, ORDERED=0\n","    HOLD=0, GAP=0, RIDE=0, ORDERED=0, PCT=`LA_PCT\n"),
("    wire [DW*PORTS-1:0] ovalue;\n","    wire [DW*PORTS-1:0] ovalue;\n    wire [8*PORTS-1:0] outil, putil;\n"),
(".ORDERED(ORDERED)) bank(",".ORDERED(ORDERED),.PCT(PCT)) bank("),
(".rq_value(ovalue),",".rq_value(ovalue),.rq_util(outil),.pr_util(putil),"),
(".HOLD(HOLD),.GAP(GAP)) l1(",".HOLD(HOLD),.GAP(GAP),.PCT(PCT)) l1("),
(".out_value(ovalue[DW*p+:DW]),",".out_value(ovalue[DW*p+:DW]),.out_util(outil[8*p+:8]),.pr_util(putil[8*p+:8]),"),
])
