// End-to-end progress, inserted in mesi_directory by run.py --progress.
// f_rank bounds the cycles until an accepted miss is answered. It falls every
// cycle, so age+rank never grows. That excludes deadlock, livelock and
// starvation at once, for any traffic from the other cores.
localparam integer FR=RIDE!=0 ? PORTS-1 : 0,
  FH=HOLD!=0 ? HOLD+2 : 0, FC=5+FH,                                   // one probe at one contested L1
  FS=SESSION!=0 ? SESSION+PORTS+MEM_CYCLES : 0,   // one line session
  FT=4*HOP+FC*BANKS+MEM_CYCLES+FR+FS,             // one transaction after LOOKUP starts
  FQ=FT+PORTS*(FT+1),                          // one request, from its arrival at home
  FA=HOP-1+FQ,                                 // the same, from its issue
  FK=2*FA+1;                                   // a dirty eviction, then the miss
wire [16*PORTS*BANKS-1:0] f_wait;              // cycles until core p answers bank b
wire [16*BANKS-1:0] f_busy;                    // cycles until bank b is idle
genvar gp,gb;
generate
for(gp=0;gp<PORTS;gp=gp+1) begin : f_prog
  wire [1:0] st=f_fsm[2*gp+:2];
  wire [15:0] ct=fl_turn[gp], hold=fl_hold[16*gp+:16], oleft=fl_left[16*gp+:16];
  wire [15:0] phi=st==0 ? 2*ct+1+(hold!=0 ? hold+2 : 0) : f_pending[gp] ? (st==1 ? 1 : 2+2*ct) :
                  st==2 ? 2+2*ct+FH : 3+2*ct;
  for(gb=0;gb<BANKS;gb=gb+1) begin : f_b
    wire [15:0] d=gb>=g_core[gp].turn ? gb-g_core[gp].turn : gb+BANKS-g_core[gp].turn;
    assign f_wait[16*(gp*BANKS+gb)+:16]=FC*d+phi;
  end
  wire [BW-1:0] home=oline[LA*gp+:LA]%BANKS;
  wire [15:0] turn=fb_turn[16*home+:16];
  wire [15:0] dist=gp>=turn ? gp-turn : gp+PORTS-turn;
  wire [15:0] busy=f_busy[16*home+:16];
  wire [15:0] q=!f_pending[gp] ? busy : oleft!=0 ? oleft+FQ : busy+(dist+1)*(FT+1);
  wire [15:0] f_rank=st==1 ? q+FA+1 : q;
  reg [15:0] age=0;
  always @(posedge clk) begin
    age<=rst || st==0 ? 0 : age+1'b1;
    if(f_started) begin
      assert(phi>=1 && phi<=FC);
      if(st!=0) assert(hold==0);
      if(st!=0) assert(f_rank>=1 && age+f_rank<=FK);
      if(st!=0) assert(age<FK);
      // An idle L1 accepts an offered request within two cycles.
      if(!$past(rst) && $past(st==0 && req_valid[gp] && !req_ready[gp]))
        assert(!(st==0 && req_valid[gp] && !req_ready[gp]));
    end
  end
end
for(gb=0;gb<BANKS;gb=gb+1) begin : f_bk
  wire [2:0] s=fb_fsm[3*gb+:3];
  wire [15:0] left=fb_left[16*gb+:16];
  wire [PORTS-1:0] riders=fb_riders[PORTS*gb+:PORTS], pend=fb_pend[PORTS*gb+:PORTS];
  reg [15:0] most, count;
  integer n;
  always @* begin
    most=0; count=0;
    for(n=0;n<PORTS;n=n+1) begin
      if(pend[n] && f_wait[16*(n*BANKS+gb)+:16]>most) most=f_wait[16*(n*BANKS+gb)+:16];
      count=count+riders[n];
    end
  end
  assign f_busy[16*gb+:16]=
    s==0 ? 0 : s==1 ? FT :
    s==2 ? (left!=0 ? left+FC*BANKS : most)+3*HOP+MEM_CYCLES+FR+FS :
    s==3 ? left+1+2*HOP+MEM_CYCLES+FR+FS :
    s==4 ? left+1+2*HOP+FR+FS :
    s==5 ? left+1+HOP+(fb_closed[gb] ? count : FR)+FS :
    s==7 ? (left!=0 ? left+PORTS : fb_closed[gb] ? count : 0)+1+HOP+MEM_CYCLES : left+1;
end
endgenerate
