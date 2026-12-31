import re
def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
s=open('dir_l1.sv').read()
i=s.index("    // Bounded ownership hold."); j=s.index("    // The probe wins unless")
s=s[:i]+"""    // Bounded ownership hold. A new owner defers probes of the line it just
    // filled for at most HOLD cycles, and only while its hits stay less than
    // GAP cycles apart (GAP=0 removes that test). A miss ends the hold.
    localparam integer KW=$clog2(HOLD+1)+1, GW=$clog2(GAP+1)+1;
    reg [KW-1:0] hold_left;
    reg [GW-1:0] quiet;
    reg [AW-OFF-1:0] hold_line;
    wire defer=HOLD!=0 && hold_left!=0 && hold_line==pr_line &&
        fsm==READY && (GAP==0 || quiet<GAP);

"""+s[j:]
i=s.index("            if(HOLD!=0) begin"); j=s.index("            if(pr_ready) core_turn<=1;")
s=s[:i]+"""            if(HOLD!=0) begin
                if(hold_left!=0) hold_left<=hold_left-1'b1;
                if(local_hit && rline==hold_line) quiet<=0;
                else if(quiet<GAP) quiet<=quiet+1'b1;
                if(req_ready && !local_hit) hold_left<=0;
                if(gr_valid && fsm==WAITGET && gr_state!=S) begin
                    hold_left<=HOLD; hold_line<=aline; quiet<=0;
                end
            end
"""+s[j:]
s=s.replace("""            hold_left<=0; hold_line<=0; lost_line<=0; score<=0;
            lost<=0; deferred<=0; earned<=0;
""","""            hold_left<=0; hold_line<=0; quiet<=0;
""").replace("HOLD=0, ADAPT=0","HOLD=0, GAP=0")
open('dir_l1.sv','w').write(s)
for f in ('mesi_directory.sv','tb_arch.sv','verify.sh','formal/run.py','formal/matrix.py'):
    t=open(f).read().replace("ADAPT","GAP").replace("adapt=","gap=")
    open(f,'w').write(t)
