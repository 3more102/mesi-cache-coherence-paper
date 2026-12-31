`timescale 1ns/1ps
// One harness for three architectures. Streams depend only on port, seed and
// workload, never on interleaving, so every design executes the same requests.
module tb_arch #(
    parameter integer ARCH=2, P=4, BANKS=1, L=4, SETS=16, A=12, D=32,
    BUS=3, HOP=1, M=0, GRAIN=1, PROTO=1, WL=6, N=1000, SEED=1, CHECK=1, GAPS=0,
    HOLD=0, GAP=0, RIDE=0, ORDERED=0,
    SESSION=0, LINGER=0, RAM=0
);
    localparam integer OFF=$clog2(L), NL=(1<<A)/L, NT=P*SETS;
    integer wl=WL, seed=SEED, think=0;   // +wl= and +seed= override without a rebuild
    reg clk=0, rst=1;
    reg [P-1:0] valid=0, wr=0;
    reg [A*P-1:0] addr=0;
    reg [D*P-1:0] data=0;
    wire [P-1:0] ready, resp;
    wire [D*P-1:0] result;
    integer hits=0, txns=0, lookups=0, useful=0, dirty=0, puts=0, evicts=0;
    integer busy_cycles=0, rides=0;
    // Message bytes: 8 per header, one word per carried store value or rider
    // reply, one line per data transfer. A bus broadcast counts as one message.
    integer bytes=0;
    localparam integer WB=(D+7)/8, LB=L*WB;
    reg measuring=0;
    integer checks=0;
    // Race coverage, directory only.
    integer c_stale=0, c_vb=0, c_upg=0, c_refetch=0, c_fwd=0, c_par=0;
    reg [D-1:0] golden [0:(1<<A)-1];
    reg check_now=0;

    function automatic integer ones(input [P-1:0] v);
        integer n;
        begin ones=0; for(n=0;n<P;n=n+1) if(v[n]) ones=ones+1; end
    endfunction

    genvar gp,gs,gb;
    generate
    if(ARCH==0) begin : g_serial
        wire busy,own,inv,wb,lh,fwd; wire [31:0] copies;
        mesi_scalable #(P,BUS,L,SETS,1,A,D,M,0,0,PROTO) dut(
            clk,rst,valid,wr,addr,data,ready,resp,result,busy,own,inv,wb,
            lh,copies,1'b0,8'd0,fwd);
        always @(negedge clk) if(measuring) begin
            if(lh) hits=hits+1;
            if(|resp && !lh) begin
                bytes=bytes+8+LB;   // upgrades are not distinguished here
                txns=txns+1; lookups=lookups+P-1; useful=useful+copies;
            end
            if(busy) busy_cycles=busy_cycles+1;
        end
    end else if(ARCH==1) begin : g_par
        wire busy,txn,ev; wire [P-1:0] h,u,d;
        mesi_snoop_parallel #(P,L,SETS,A,D,BUS,M,PROTO) dut(
            clk,rst,valid,wr,addr,data,ready,resp,result,busy,h,u,d,txn,ev);
        always @(posedge clk) if(measuring) begin
            hits=hits+ones(h);
            if(txn) begin
                txns=txns+1; lookups=lookups+P-1;
                bytes=bytes+8+(dut.held ? 0 : LB);
            end
            useful=useful+ones(u); dirty=dirty+ones(d);
            if(ev) begin puts=puts+1; bytes=bytes+8+LB; end
            if(busy) busy_cycles=busy_cycles+1;
        end
        if(CHECK) begin : g_check
            integer i,j,y;
            always @(posedge check_now) for(i=0;i<NT;i=i+1) if(dut.state[i]!=0) begin
                if(dut.tags[i]%SETS!=i%SETS) $fatal(1,"set");
                for(y=0;y<L;y=y+1)
                    if(dut.cache[i][D*y+:D]!==golden[dut.tags[i]*L+y]) $fatal(1,"copy data");
                for(j=i%SETS;j<NT;j=j+SETS)
                    if(j!=i && dut.state[j]!=0 && dut.tags[j]==dut.tags[i] &&
                       (dut.state[i]!=1 || dut.state[j]!=1)) $fatal(1,"SWMR");
                checks=checks+1;
            end
        end
    end else begin : g_dir
        wire [BANKS-1:0] busy;
        wire [P-1:0] h,g,w,pr,u,d,gr,rd;
        mesi_directory #(P,BANKS,L,SETS,A,D,HOP,M,GRAIN,PROTO,HOLD,GAP,RIDE,ORDERED,
            SESSION,LINGER,RAM) dut(
            clk,rst,valid,wr,addr,data,ready,resp,result,busy,h,g,w,pr,u,d,gr,rd);
        integer n;
        // Store requests carry their word only when riding is built in.
        wire [P-1:0] otw;
        for(gp=0;gp<P;gp=gp+1) begin : g_t
            assign otw[gp]=RIDE!=0 && dut.otype[2*gp];
        end
        always @(posedge clk) if(measuring) begin
            hits=hits+ones(h); txns=txns+ones(g); lookups=lookups+ones(pr);
            useful=useful+ones(u); dirty=dirty+ones(d); puts=puts+ones(w);
            rides=rides+ones(rd);
            // Request, grant and unblock headers; probe and reply headers.
            bytes=bytes+ones(g)*8+ones(g & otw)*WB+(ones(gr)-ones(rd))*((ORDERED!=0 ? 8 : 16)+LB)+ones(rd)*(8+WB)
                +ones(pr)*16+ones(d)*LB+ones(w)*(16+LB);
            for(n=0;n<BANKS;n=n+1) if(busy[n]) busy_cycles=busy_cycles+1;
        end
        if(CHECK) begin : g_check
            wire [2:0] st [0:NT-1];
            wire [A-OFF-1:0] tg [0:NT-1];
            wire [D*L-1:0] ln [0:NT-1];
            localparam NG=(P+GRAIN-1)/GRAIN, PW=$clog2(P), IW=NG>PW?NG:PW;
            wire own [0:NL-1];
            wire [IW-1:0] info [0:NL-1];
            wire [D*L-1:0] mm [0:NL-1];
            wire bz [0:BANKS-1];
            for(gp=0;gp<P;gp=gp+1) for(gs=0;gs<SETS;gs=gs+1) begin : g_l
                assign st[gp*SETS+gs]=dut.g_core[gp].l1.state[gs];
                assign tg[gp*SETS+gs]=dut.g_core[gp].l1.tags[gs];
                assign ln[gp*SETS+gs]=dut.g_core[gp].l1.cache[gs];
            end
            for(gp=0;gp<P;gp=gp+1) begin : g_c
                always @(posedge clk) if(measuring && dut.g_core[gp].l1.pr_ready) begin
                    if(dut.g_core[gp].l1.pr_vb) c_vb=c_vb+1;
                    if(dut.g_core[gp].l1.pr_inv && dut.g_core[gp].l1.pr_hit &&
                       dut.g_core[gp].l1.fsm==2 && dut.g_core[gp].l1.wr &&
                       dut.g_core[gp].l1.aline==dut.g_core[gp].l1.pr_line) c_upg=c_upg+1;
                end
            end
            always @(posedge clk) if(measuring && (busy & (busy-1'b1))!=0) c_par=c_par+1;
            for(gb=0;gb<BANKS;gb=gb+1) begin : g_b
                always @(posedge clk) if(measuring && SESSION!=0 &&
                    dut.g_bank[gb].bank.fsm==7) begin
                    if(dut.g_bank[gb].bank.owned[dut.g_bank[gb].bank.x] ||
                       dut.g_bank[gb].bank.entry!=0)
                        $fatal(1,"open session retains directory owner");
                    if(dut.g_bank[gb].bank.hand &&
                       dut.g_bank[gb].bank.rq_type[2*dut.g_bank[gb].bank.rider+:2]!=2'd1)
                        $fatal(1,"read request used store handover");
                end
                always @(posedge clk) if(measuring && dut.g_bank[gb].bank.fsm==1) begin
                    if(dut.g_bank[gb].bank.kind==2 && !dut.g_bank[gb].bank.mine) c_stale=c_stale+1;
                    if(dut.g_bank[gb].bank.kind!=2 && dut.g_bank[gb].bank.mine) c_refetch=c_refetch+1;
                end
                always @(posedge clk) if(measuring && dut.g_bank[gb].bank.fsm==5 &&
                    dut.g_bank[gb].bank.left==0 && dut.g_bank[gb].bank.kind==1 &&
                    dut.g_bank[gb].bank.supplied_q) c_fwd=c_fwd+1;
                assign bz[gb]=dut.g_bank[gb].bank.busy;
                for(gs=0;gs<NL/BANKS;gs=gs+1) begin : g_m
                    assign own[gs*BANKS+gb]=dut.g_bank[gb].bank.owned[gs];
                    assign info[gs*BANKS+gb]=dut.g_bank[gb].bank.known[gs] ? dut.g_bank[gb].bank.info[gs] : 0;
                    assign mm[gs*BANKS+gb]=dut.g_bank[gb].bank.stored[gs] ? dut.g_bank[gb].bank.mem[gs] : 0;
                end
            end
            integer i,j,y,t;
            reg [NL-1:0] held_dirty;
            always @(posedge check_now) begin
                held_dirty=0;
                for(i=0;i<NT;i=i+1) if(st[i]!=0) begin
                    t=tg[i];
                    if(t%SETS!=i%SETS) $fatal(1,"set");
                    if(st[i]>3 || (PROTO==0 && st[i]==2)) $fatal(1,"illegal state");
                    if(st[i]==3) held_dirty[t]=1;
                    for(y=0;y<L;y=y+1)
                        if(ln[i][D*y+:D]!==golden[t*L+y]) $fatal(1,"copy data line %0d",t);
                    for(j=i%SETS;j<NT;j=j+SETS)
                        if(j!=i && st[j]!=0 && tg[j]==t && (st[i]!=1 || st[j]!=1)) $fatal(1,"SWMR");
                    // Only judge home metadata when no transaction is open.
                    if(!bz[t%BANKS]) begin
                        if(st[i]!=1 && !(own[t] && info[t][PW-1:0]==i/SETS)) $fatal(1,"owner lost");
                        if(st[i]==1 && !(!own[t] && info[t][(i/SETS)/GRAIN])) $fatal(1,"sharer lost");
                    end
                    checks=checks+1;
                end
                for(i=0;i<NL;i=i+1) if(!own[i] && !bz[i%BANKS])
                    for(y=0;y<L;y=y+1)
                        if(mm[i][D*y+:D]!==golden[i*L+y]) $fatal(1,"memory line %0d",i);
            end
        end
    end
    endgenerate

    // Independent stream per port.
    reg [31:0] rng [0:P-1];
    reg [31:0] gap_rng, nap_rng [0:P-1];
    integer nap [0:P-1];
    integer issued [0:P-1], done [0:P-1], since [0:P-1];
    reg outstanding [0:P-1];
    reg pend_wr [0:P-1];
    reg [A-1:0] pend_addr [0:P-1];
    reg [D-1:0] pend_data [0:P-1];
    localparam integer HB=65536;
    integer hist [0:HB-1];
    real sum_lat, port_sum [0:P-1], js, jq;
    integer worst;

    function automatic [31:0] step(input [31:0] s);
        begin
            step=s; step=step^(step<<13); step=step^(step>>17); step=step^(step<<5);
        end
    endfunction

    // Lines 0..63 are shared. Port p owns 16 lines from 64+16p (capacity: 32p).
    task pick(input integer p);
        reg [31:0] r1,r2; integer ln, wd; reg w;
        begin
            r1=step(rng[p]); r2=step(r1); rng[p]=step(r2);
            wd=r1[4:3]%L; ln=0; w=r1[0];
            case(wl)
                0: begin ln=64+16*p+r1[11:8]; w=r1[2:0]<3; end          // private
                1: begin ln=r1[11:8]; w=0; end                          // read shared
                2: begin ln=0; wd=0; w=1; end                           // true sharing
                3: begin ln=p/L; wd=p%L; w=1; end                       // false sharing
                4: begin ln=issued[p]/8%16; w=(p==ln%P); end            // producer/consumers
                5: begin ln=r1[31:8]%NL; end                            // uniform, 50% store
                6: begin                                               // 90% private
                    w=r1[2:0]<2;
                    if(r2[15:8]<26) ln=r1[13:8]; else ln=64+16*p+r1[11:8];
                end
                7: begin                                               // migratory pairs
                    if(issued[p]%2==0) begin ln=r1[10:8]; w=0; wd=0; end
                    else begin ln=pend_addr[p]/L; wd=0; w=1; end
                end
                8: begin ln=(32*p+r1[12:8])%NL; w=r1[2:0]<3; end          // capacity
                10: begin ln=64+16*p+(issued[p]/L)%16; wd=issued[p]%L;     // private stream, 25% store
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
                    ln=r1[8] ? r1[31:9]%4 : r1[31:9]%NL;
                end
            endcase
            addr[A*p+:A]=ln*L+wd; wr[p]=w; data[D*p+:D]=r2^(p<<4);
            valid[p]=1;
            pend_wr[p]=w; pend_addr[p]=ln*L+wd; pend_data[p]=data[D*p+:D];
        end
    endtask

    integer i,j,cyc,total,finished,p50,p99,acc,resets;
    reg [P-1:0] fired;
    task tick; begin
        #1 fired=ready & valid;
        if((ready & ~valid)!=0) $fatal(1,"ready without valid");
        #4 clk=1; #4;
        cyc=cyc+1;
        // Loads linearize before stores of this cycle. Exclusive ownership
        // makes a same-cycle load and store of one word illegal.
        for(i=0;i<P;i=i+1) if(resp[i]) begin
            if(!outstanding[i] && !fired[i]) $fatal(1,"spurious response");
            for(j=0;j<P;j=j+1) if(j!=i && resp[j] && pend_wr[i] && pend_addr[i]==pend_addr[j])
                $fatal(1,"overlapping conflicting commits");
            if(!pend_wr[i] && result[D*i+:D]!==golden[pend_addr[i]])
                $fatal(1,"stale load port %0d addr %0d got %h want %h cycle %0d",i,
                       pend_addr[i],result[D*i+:D],golden[pend_addr[i]],cyc);
            if(pend_wr[i] && result[D*i+:D]!==pend_data[i]) $fatal(1,"store echo");
        end
        for(i=0;i<P;i=i+1) if(resp[i]) begin
            if(pend_wr[i]) golden[pend_addr[i]]=pend_data[i];
            done[i]=done[i]+1; finished=finished+1;
            j=cyc-since[i];
            sum_lat=sum_lat+j; port_sum[i]=port_sum[i]+j;
            if(j>worst) worst=j;
            hist[j<HB ? j : HB-1]=hist[j<HB ? j : HB-1]+1;
            outstanding[i]=0;
            // Think time after this response, uniform with the given mean.
            nap_rng[i]=step(nap_rng[i]);
            nap[i]=(nap_rng[i]>>4)%(2*think+1);
        end
        for(i=0;i<P;i=i+1) if(fired[i]) begin
            valid[i]=0;
            if(!resp[i]) outstanding[i]=1;
        end
        if(CHECK) begin check_now=1; #0; check_now=0; end
        clk=0;
        for(i=0;i<P;i=i+1) if(!valid[i] && !outstanding[i] && issued[i]<N) begin
            gap_rng=step(gap_rng);
            if(nap[i]!=0) nap[i]=nap[i]-1;
            else if(GAPS==0 || gap_rng[1:0]==0) begin
                pick(i); issued[i]=issued[i]+1; since[i]=cyc;
            end
        end
        // Covers deadlock, livelock and starvation of any single core.
        for(i=0;i<P;i=i+1)
            if((valid[i] || outstanding[i]) && cyc-since[i]>64*P*(4*HOP+2*M+BUS+4)+2*P*(HOLD+SESSION))
                $fatal(1,"starved port %0d after %0d cycles",i,cyc-since[i]);
        #1;
    end endtask
    task restart; begin
        rst=1; valid=0; measuring=0;
        #5 clk=1; #5 clk=0;
        #1;
        if((resp|ready)!=0) $fatal(1,"reset outputs");
        for(i=0;i<(1<<A);i=i+1) golden[i]=0;
        for(i=0;i<HB;i=i+1) hist[i]=0;
        for(i=0;i<P;i=i+1) begin
            issued[i]=0; done[i]=0; outstanding[i]=0; port_sum[i]=0; since[i]=0;
            pend_wr[i]=0; pend_addr[i]=0; pend_data[i]=0;
            rng[i]=32'h9e3779b9*(seed*64+i+1)^32'h5bd1e995;
            nap[i]=0; nap_rng[i]=32'h2545f491*(seed*64+i+1)^32'h6c078965;
        end
        gap_rng=32'h341c4d23+seed;
        cyc=0; finished=0; sum_lat=0; worst=0;
        rst=0;
    end endtask
    initial begin
        if(!$value$plusargs("wl=%d",wl)) wl=WL;
        if(!$value$plusargs("seed=%d",seed)) seed=SEED;
        if(!$value$plusargs("think=%d",think)) think=0;
        restart;
        if(CHECK) begin
            // Cancel live transactions at several depths, then start clean.
            for(resets=0;resets<6;resets=resets+1) begin
                repeat(7+5*resets) tick;
                restart;
            end
        end
        measuring=1;
        for(i=0;i<P;i=i+1) begin pick(i); issued[i]=1; end
        while(finished<N*P) tick;
        measuring=0;
        for(i=0;i<P;i=i+1) if(done[i]!=N) $fatal(1,"lost or duplicated");
        acc=0; p50=-1; p99=-1;
        for(i=0;i<HB;i=i+1) begin
            acc=acc+hist[i];
            if(p50<0 && acc*2>=N*P) p50=i;
            if(p99<0 && acc*100.0>=99.0*N*P) p99=i;
        end
        js=0; jq=0;
        for(i=0;i<P;i=i+1) begin
            js=js+N/port_sum[i]; jq=jq+(N/port_sum[i])*(N/port_sum[i]);
        end
        if(CHECK) $display("PASS arch=%0d P=%0d B=%0d L=%0d S=%0d hop=%0d mem=%0d grain=%0d proto=%0d hold=%0d gap=%0d ride=%0d ordered=%0d wl=%0d seed=%0d ops=%0d txns=%0d probes=%0d dirty=%0d puts=%0d checks=%0d stale=%0d vbprobe=%0d lostupg=%0d refetch=%0d fwd=%0d parallel=%0d rides=%0d",
            ARCH,P,BANKS,L,SETS,HOP,M,GRAIN,PROTO,HOLD,GAP,RIDE,ORDERED,wl,seed,N*P,txns,lookups,dirty,puts,checks,
            c_stale,c_vb,c_upg,c_refetch,c_fwd,c_par,rides);
        else $display("ROW,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0.4f,%0d,%0d,%0d,%0.5f,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
            ARCH,P,BANKS,L,SETS,BUS,HOP,M,GRAIN,PROTO,HOLD,GAP,RIDE,ORDERED,wl,seed,think,N*P,cyc,
            sum_lat/(N*P),p50,p99,worst,js*js/(P*jq),
            hits,txns,lookups,useful,dirty,puts,busy_cycles,rides,bytes);
        $finish;
    end
endmodule
