// Insert inside adaptive_bridge. Reset-once, unconstrained external requests.
reg fa_started = 0;
(* anyconst *) reg [AW-1:0] fa_watch;
reg [DW-1:0] fa_golden;
reg fa_pending;
reg [PW-1:0] fa_owner;
reg [AW-1:0] fa_addr;
reg [DW-1:0] fa_expected;
always @(posedge clk) begin
  fa_started <= 1;
  assume(rst == !fa_started);
  if (rst) begin
    fa_golden <= 0;
    fa_pending <= 0;
    fa_owner <= 0;
    fa_addr <= 0;
    fa_expected <= 0;
  end else begin
    if (|resp_valid) begin
      assert(fa_pending);
      assert(resp_valid == ({{(PORTS-1){1'b0}},1'b1} << fa_owner));
      if (fa_addr == fa_watch)
        assert(resp_data[DW*fa_owner+:DW] == fa_expected);
      fa_pending <= 0;
    end
    if (|req_ready) begin
      assert(!fa_pending || |resp_valid);
      fa_pending <= 1;
      fa_owner <= choice;
      fa_addr <= incoming;
      fa_expected <= req_write[choice] ? req_data[DW*choice+:DW] : fa_golden;
      if (incoming == fa_watch && req_write[choice])
        fa_golden <= req_data[DW*choice+:DW];
    end
  end
  if (fa_started) begin
    assert(phase <= FINISH);
    assert((req_ready & ~req_valid)==0);
    assert((req_ready & (req_ready-1'b1))==0);
    if (phase != IDLE) assert(req_ready==0);
    if (migrating) begin
      assert(!bank && split[line]);
      assert(resp_valid==0);
    end
    if (!ENABLE) assert(split==0 && !migrating);
    if (!$past(rst)) begin
      assert((split & $past(split))==$past(split));
      if ($past(phase==DST_WAIT && sv[port_id])) begin
        if ($past(cursor)==WORDS-1) assert(phase==FINISH);
        else begin
          assert(phase==SRC);
          assert(cursor==$past(cursor)+1'b1);
        end
      end
      if ($past(phase==SRC_WAIT && lv[port_id])) begin
        assert(phase==DST);
        assert(copy_data==$past(lo[DW*port_id+:DW]));
      end
    end
    cover(migrating && addr==fa_watch && fa_golden!=0);
    cover(|resp_valid && split[fa_watch[AW-1:OFF]] && fa_addr==fa_watch);
  end
end
