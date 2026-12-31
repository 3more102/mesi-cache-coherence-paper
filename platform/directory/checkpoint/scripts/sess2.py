def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('dir_bank.sv',[
("    wire stay=due && !riding && SESSION!=0 && joined;\n","""    // Requests for other lines. They stop a session from starting, and end
    // one by giving the line to the last store of a round. That avoids
    // writing the array and reading it back.
    wire others=(rq_valid & ~elig)!=0;
    wire stay=due && !riding && SESSION!=0 && joined && !others;
    wire hand=open && riding && others && (ride_set & ~ride_bit)==0 && rq_type[2*rider+:2]==GETM;
"""),
("    assign gr_kind=stay ? I :","    assign gr_kind=hand ? M : stay ? I :"),
("                OPEN: if(riding) begin\n","""                OPEN: if(hand) begin
                    closed<=0; riders<=0;
                    owned[x]<=1; info[x]<=rider;
                    fsm<=ORDERED!=0 ? IDLE : UNBLOCK; left<=HOP-1;
                end else if(riding) begin
"""),
])
