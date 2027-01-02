def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('tb_arch.sv',[
("    integer busy_cycles=0, grants=0;\n","""    integer busy_cycles=0, rides=0;
    // Message bytes: 8 per header, one word per carried store value or rider
    // reply, one line per data transfer. A bus broadcast counts as one message.
    integer bytes=0;
    localparam integer WB=(D+7)/8, LB=L*WB;
"""),
("            if(|resp && !lh) begin\n","            if(|resp && !lh) begin\n                bytes=bytes+8+LB;   // upgrades are not distinguished here\n"),
("            if(txn) begin txns=txns+1; lookups=lookups+P-1; end\n","""            if(txn) begin
                txns=txns+1; lookups=lookups+P-1;
                bytes=bytes+8+(dut.held ? 0 : LB);
            end
"""),
("            if(ev) puts=puts+1;\n","            if(ev) begin puts=puts+1; bytes=bytes+8+LB; end\n"),
("            useful=useful+ones(u); dirty=dirty+ones(d); puts=puts+ones(w);\n","""            useful=useful+ones(u); dirty=dirty+ones(d); puts=puts+ones(w);
            rides=rides+ones(rd);
            // Request, grant and unblock headers; probe and reply headers.
            bytes=bytes+ones(g)*8+ones(g & otw)*WB+(ones(gr)-ones(rd))*(16+LB)+ones(rd)*(8+WB)
                +ones(pr)*16+ones(d)*LB+ones(w)*(16+LB);
"""),
("        integer n;\n        always @(posedge clk) if(measuring) begin\n            hits=hits+ones(h); txns","""        integer n;
        // Store requests carry their word only when riding is built in.
        wire [P-1:0] otw;
        for(gp=0;gp<P;gp=gp+1) begin : g_t
            assign otw[gp]=RIDE!=0 && dut.otype[2*gp];
        end
        always @(posedge clk) if(measuring) begin
            hits=hits+ones(h); txns"""),
("                default: begin                                         // verification mix\n","""                10: begin ln=64+16*p+(issued[p]/L)%16; wd=issued[p]%L;     // private stream, 25% store
                    if((issued[p]/(16*L))%2==1) ln=(ln+16*P)%NL; w=(wd==L-1); end
                11: begin ln=r1[11:8]; w=(r2[7:0]<13); end              // 95% read, 16 hot lines
                12: begin ln=r1[11:8]; w=(r2[7:0]<205); end             // 80% write, 16 hot lines
                13: begin ln=64+16*p; wd=p%L; w=1; end                  // false sharing, padded control
                14: begin                                              // mixed contention
                    w=r1[2:0]<3;
                    if(r2[15:8]<26) begin ln=p/L; wd=p%L; w=1; end      // 10% falsely shared store
                    else if(r2[15:8]<39) begin ln=0; wd=0; w=r1[0]; end // 5% one hot word
                    else if(r2[15:8]<64) ln=r1[13:8];                   // 10% shared region
                    else ln=64+16*p+r1[11:8];
                end
                15: begin                                              // hot read-modify-write, then private
                    case(issued[p]%8)
                        0: begin ln=r1[8]; wd=0; w=0; end
                        1: begin ln=pend_addr[p]/L; wd=0; w=1; end
                        default: ln=64+16*p+r1[11:8];
                    endcase
                end
                default: begin                                         // verification mix
"""),
("        if(cyc>N*P*(200*(HOP+M+BUS+1)+HOLD+think)) $fatal(1,\"deadlock or livelock done=%0d\",finished);\n","""        // Covers deadlock, livelock and starvation of any single core.
        for(i=0;i<P;i=i+1)
            if((valid[i] || outstanding[i]) && cyc-since[i]>64*P*(4*HOP+2*M+BUS+4)+2*P*HOLD)
                $fatal(1,"starved port %0d after %0d cycles",i,cyc-since[i]);
"""),
(" gap=%0d wl="," gap=%0d ride=%0d wl="),
("GRAIN,PROTO,HOLD,GAP,wl,seed,N*P,txns","GRAIN,PROTO,HOLD,GAP,RIDE,wl,seed,N*P,txns"),
(" parallel=%0d\","," parallel=%0d rides=%0d\","),
("c_fwd,c_par);","c_fwd,c_par,rides);"),
('$display("ROW,%0d,','$display("ROW,%0d,%0d,%0d,%0d,'),
("GRAIN,PROTO,HOLD,GAP,wl,seed,think","GRAIN,PROTO,HOLD,GAP,RIDE,wl,seed,think"),
("hits,txns,lookups,useful,dirty,puts,busy_cycles);","hits,txns,lookups,useful,dirty,puts,busy_cycles,rides,bytes);"),
])
