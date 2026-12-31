// Inserted in mesi_directory by run.py. One symbolic word stands for every
// word. The assertions together are closed under one-step induction.
(* anyconst *) reg [AW-1:0] f_watch;
reg [DW-1:0] f_golden;
reg f_started=0;
wire [LA-1:0] f_wl=f_watch>>OFF;
localparam integer PWF=$clog2(PORTS), NGF=(PORTS+GRAIN-1)/GRAIN, IWF=NGF>PWF ? NGF : PWF;
wire [PORTS-1:0] f_commit, f_load, f_m, f_e, f_s, f_vb, f_pending;
wire [DW*PORTS-1:0] f_cdata, f_loadword, f_word, f_vbword;
wire [3*PORTS-1:0] f_st;
wire [2*PORTS-1:0] f_fsm;
wire [BANKS-1:0] fb_owned, fb_sup, fb_closed;
wire [IWF*BANKS-1:0] fb_info;
wire [DW*BANKS-1:0] fb_memw, fb_grw, fb_dataw;
wire [3*BANKS-1:0] fb_fsm, fb_gs;
wire [PWF*BANKS-1:0] fb_src;
wire [2*BANKS-1:0] fb_kind;
wire [PORTS*BANKS-1:0] fb_pend;
wire [LA*BANKS-1:0] fb_line;
wire [PORTS-1:0] fl_turn;
wire [16*PORTS-1:0] fl_hold, fl_left;
wire [PORTS*BANKS-1:0] fb_riders;
wire [16*BANKS-1:0] fb_turn, fb_left;
// Select the home of the watched line.
wire [BW-1:0] fh=f_wl%BANKS;
wire h_owned=fb_owned[fh], h_sup=fb_sup[fh], h_closed=fb_closed[fh];
wire [IWF-1:0] h_info=fb_info[IWF*fh+:IWF];
wire [DW-1:0] h_mem=fb_memw[DW*fh+:DW], h_gr=fb_grw[DW*fh+:DW], h_data=fb_dataw[DW*fh+:DW];
wire [2:0] h_fsm=fb_fsm[3*fh+:3], h_gs=fb_gs[3*fh+:3];
wire [PWF-1:0] h_src=fb_src[PWF*fh+:PWF];
wire [1:0] h_kind=fb_kind[2*fh+:2];
wire [PORTS-1:0] h_pend=fb_pend[PORTS*fh+:PORTS];
wire h_t=h_fsm!=0 && fb_line[LA*fh+:LA]==f_wl;   // transaction on this line
wire h_after=h_t && h_fsm>=2 && h_fsm<=5;         // directory already updated
wire h_get=h_after && h_kind!=2;
wire h_open=h_t && h_fsm==7;                       // line session: home has the only copy
wire f_dirty=|f_m || |f_vb;
reg [DW-1:0] f_next;
integer fi;
always @* begin
  f_next=f_golden;
  for(fi=0;fi<PORTS;fi=fi+1) if(f_commit[fi]) f_next=f_cdata[DW*fi+:DW];
end
always @(posedge clk) begin
  f_started<=1;
  assume(rst==!f_started);
  if(rst) f_golden<=0; else f_golden<=f_next;
  if(f_started) begin
    assert((f_commit & (f_commit-1'b1))==0);
    if(h_owned) assert(h_info[PWF-1:0]<PORTS);
    // Home memory is current unless a dirty copy, a forwarded store or a
    // rider's store exists. The last two live in the pending grant.
    if(!f_dirty && !(h_get && h_kind==1 && (h_sup || h_closed)) && !h_open) assert(h_mem==f_golden);
    if(h_open) assert(!h_owned && h_info==0 && !f_dirty && f_e==0 && f_s==0 && h_gr==f_golden);
    if(!h_owned) assert(!(|f_m) && !(|f_e) || (h_t && h_fsm==2));
    if(PROTOCOL==0 && h_get) assert(h_gs!=2);
    if(h_get) begin
      if(h_kind==1) assert(h_owned && h_info[PWF-1:0]==h_src);
      else if(h_gs==2) assert(h_owned && h_info[PWF-1:0]==h_src);
      else assert(!h_owned && h_info[h_src/GRAIN]);
      if(h_fsm!=2 || h_sup || !f_dirty) assert(h_gr==f_golden);
      if(h_fsm==2 && h_kind==0) assert((h_pend & (h_pend-1'b1))==0);
      if(h_sup) assert(!f_dirty && f_e==0);
    end
  end
end
genvar fp,fq,fb;
generate for(fp=0;fp<PORTS;fp=fp+1) begin : f_core
  assign f_m[fp]=f_st[3*fp+:3]==3;
  assign f_e[fp]=f_st[3*fp+:3]==2;
  assign f_s[fp]=f_st[3*fp+:3]==1;
  wire own=f_m[fp] || f_e[fp] || f_vb[fp];
  wire home=h_owned && h_info[PWF-1:0]==fp;
  wire src=h_t && h_src==fp;
  wire probed=h_t && h_fsm==2 && h_pend[fp];
  wire [BANKS-1:0] serving;
  for(fb=0;fb<BANKS;fb=fb+1) begin : f_link
    assign serving[fb]=fb_fsm[3*fb+:3]!=0 && fb_fsm[3*fb+:3]!=6 && fb_fsm[3*fb+:3]!=7 && fb_src[PWF*fb+:PWF]==fp;
    always @(posedge clk) if(f_started && serving[fb]) begin
      // A bank in service agrees with the message its requester sent.
      assert(!f_pending[fp] && f_fsm[2*fp+:2]!=0);
      assert(fb_kind[2*fb+:2]==otype[2*fp+:2] && fb_line[LA*fb+:LA]==oline[LA*fp+:LA]);
      assert((fb_kind[2*fb+:2]==2)==(f_fsm[2*fp+:2]==1));
    end
  end
  always @(posedge clk) if(f_started) begin
    // No accepted request is lost or served twice.
    assert((serving & (serving-1'b1))==0);
    assert((f_fsm[2*fp+:2]!=0 && !f_pending[fp])==(|serving));
    // Data values.
    if(f_st[3*fp+:3]!=0) assert(f_word[DW*fp+:DW]==f_golden);
    if(f_vb[fp]) assert(f_vbword[DW*fp+:DW]==f_golden);
    if(f_load[fp]) assert(f_loadword[DW*fp+:DW]==f_golden);
    if(src && h_kind==2 && h_fsm<=5 && f_vb[fp]) assert(h_data==f_golden);
    // Every owner and sharer is known at home, or its probe is outstanding.
    if(own) assert(probed || (home && !(h_get && !src)) ||
                   (src && h_kind==2 && h_after));
    if(own && src) assert(h_fsm>=6 || h_kind==2);
    if(own && src && h_kind==2 && h_after) assert(h_mem==f_golden && !h_owned);
    if(f_s[fp]) assert(probed || (!h_owned && h_info[fp/GRAIN]));
    if(f_s[fp] && h_after && h_kind==1) assert(probed);
    if(own && h_get) assert(probed);
    if(probed && h_kind==0) assert(!h_owned && h_info[fp/GRAIN]);
    // A writeback whose data was already taken must stay stale.
    if(f_fsm[2*fp+:2]==1 && oline[LA*fp+:LA]==f_wl && !f_vb[fp]) assert(!home);
    // During an exclusive grant nobody else holds the line.
    if(h_get && h_gs==2) assert(f_st[3*fp+:3]==0 && !f_vb[fp]);
    if(h_get && h_kind==0 && h_owned) assert(h_gs==2);
    // Without E, a registered owner really holds a dirty line.
    if(PROTOCOL==0) assert(!f_e[fp] && (!home || own || (src && h_get)));
    // Fills and rider replies to one core never arrive back to back. A
    // writeback reply can be followed at once by a ride at another bank.
    if(!$past(rst)) assert(!($past(g_core[fp].gv && !g_core[fp].gput) && g_core[fp].gv));
  end
  for(fq=fp+1;fq<PORTS;fq=fq+1) begin : f_pair
    wire oq=f_m[fq] || f_e[fq] || f_vb[fq];
    always @(posedge clk) if(f_started) begin
      assert(!(own && (oq || f_s[fq])));
      assert(!(oq && f_s[fp]));
    end
  end
end endgenerate
`ifdef COVERS
always @(posedge clk) if(f_started) begin
  cover(h_t && h_fsm==1 && h_kind==2 && !(h_owned && h_info[PWF-1:0]==h_src)); // stale PUTM
  cover(|(f_vb & pready) && h_t && h_fsm==2 && f_golden!=0);                 // probe hits victim buffer
  cover(h_t && h_fsm==1 && h_kind==0 && h_owned && h_info[PWF-1:0]==h_src); // silent E drop, refetch
  cover(h_get && h_kind==1 && h_sup && f_golden!=0);                        // dirty forward to writer
  if(RIDE%2==1) begin
    cover(|(ev_ride & f_commit) && h_sup);                                  // store rides on a dirty forward
    if(PORTS>2) cover(|(ev_ride & f_load) && h_closed && f_golden!=0);       // load rides after an earlier rider
  end
  if(RIDE/2==1) cover(h_get && h_kind==0 && h_closed && f_golden!=0);         // reader rides, E becomes S
  if(SESSION!=0) begin
    cover(h_open && |(ev_ride & f_commit));                                 // store served in a session
    cover(h_open && |(ev_grant & ~ev_ride) && f_golden!=0);                  // a session hands the line over
    if(MEM_CYCLES!=0) cover(h_t && h_fsm==6 && h_kind==1 && !h_owned && f_golden!=0);           // a session ends at home
  end
  if(BANKS>1) cover(&bank_busy && fb_fsm[2:0]==5 && fb_fsm[5:3]==5);          // concurrent grants
end
`endif
