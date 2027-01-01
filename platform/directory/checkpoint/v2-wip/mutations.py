"""Single-edit faults. Each site must occur exactly once in its file."""
L1, BANK, TOP = "dir_l1.sv", "dir_bank.sv", "mesi_directory.sv"
MUTATIONS = {
    "accept-stale-putm": (BANK, "wire mine=is_owned && entry[PW-1:0]==src;", "wire mine=kind==PUTM || (is_owned && entry[PW-1:0]==src);"),
    "drop-putm-data": (BANK, "mem_we=1; mem_d=data; info_we=1;", "info_we=1;"),
    "forget-owner-as-sharer": (BANK, "(is_owned ? owner_bit : entry)|src_bit", "(is_owned ? 0 : entry)|src_bit"),
    "forget-new-sharer": (BANK, "(is_owned ? owner_bit : entry)|src_bit", "(is_owned ? owner_bit : entry)"),
    "skip-first-sharer-probe": (BANK, "(kind==GETM && entry[t/GRAIN])", "(kind==GETM && t!=0 && entry[t/GRAIN])"),
    "exclusive-with-sharers": (BANK, "(!is_owned && entry==0 && PROTOCOL!=0)", "(!is_owned && PROTOCOL!=0)"),
    "ignore-dirty-reply": (BANK, "gr_data<=merged; supplied_q<=1;", "supplied_q<=1;"),
    "lose-dirty-downgrade": (BANK, "mem_we=1; mem_d=merged;", ""),
    "victim-buffer-silent": (L1, "assign pr_dirty=pr_vb ||", "assign pr_dirty="),
    "probe-keeps-copy": (L1, "state[pset]<=pr_inv ? I : S;", "state[pset]<=S;"),
    "downgrade-keeps-owner": (L1, "state[pset]<=pr_inv ? I : S;", "if(pr_inv) state[pset]<=I;"),
    "store-hit-in-shared": (L1, "(!req_write || state[rset]>=E)", "(!req_write || state[rset]>=S)"),
    "drop-dirty-victim": (L1, "wire victim_dirty=!hit && state[rset]==M;", "wire victim_dirty=1'b0;"),
    "fill-drops-store": (L1, "if(wr) filled[aword*DW+:DW]=value;", ""),
    # Concurrency between probes, replies and the core.
    "close-on-first-reply": (BANK, "if((pend & ~pr_ready)==0) begin", "if(pr_ready!=0) begin"),
    "probe-misses-victim": (L1, "wire pr_vb=vb_valid && vb_line==pr_line;", "wire pr_vb=1'b0;"),
    "hit-during-probe": (L1, "assign req_ready=!rst && want_core && (core_turn || !want_probe);", "assign req_ready=!rst && want_core;"),
    # Riding.
    "rider-store-lost": (BANK, "end else if(rq_type[2*rider+:2]==GETM) begin\n                        joined", "end else if(1'b0) begin\n                        joined"),
    "upgrade-keeps-copy": (L1, "before it arrives.\n                    state[rset]<=I;", "before it arrives.\n                    if(!hit) state[rset]<=I;"),
    "rider-not-recorded": (BANK, "|(one<<(rider/GRAIN));", ";"),
    "reader-rides-on-exclusive": (BANK, "                        gr_state<=S;\n                        owned[x]<=0;", "                        owned[x]<=0;"),
    "rider-keeps-line": (BANK, "kind==GETM ? I : S;", "S;"),
    # Line sessions.
    "session-store-lost": (BANK, "idle<=LINGER;\n                    if(rq_type[2*rider+:2]==GETM)", "idle<=LINGER;\n                    if(1'b0)"),
    "session-requester-store-lost": (BANK, "gr_data[rq_word[(OFF+1)*src+:OFF+1]*DW+:DW]<=rq_value[DW*src+:DW];", ""),
    "session-requester-keeps-copy": (BANK, "hand ? M : stay ? I : !riding", "hand ? M : !riding"),
    "session-not-written-back": (BANK, "else if(close) mem_we=1;", ""),
    "session-keeps-old-owner": (BANK, "closed<=0;\n                    owned[x]<=0;", "closed<=0;"),
    "handover-forgets-owner": (BANK, "closed<=0; riders<=0;\n                    owned[x]<=1;", "closed<=0; riders<=0;"),
    "handover-names-wrong-owner": (BANK, "info_we=1; info_d=rider;", "info_we=1; info_d=src;"),
    "handover-without-store": (BANK, "(ride_set & ~ride_bit)==0 && rq_type[2*rider+:2]==GETM;", "(ride_set & ~ride_bit)==0;"),
    # Storage in RAM.
    "ram-reads-previous-request": (BANK, "wire [AW-OFF-1:0] next_line=rq_line[(AW-OFF)*choice+:AW-OFF];", "wire [AW-OFF-1:0] next_line=line;"),
    "ram-entry-not-forwarded": (BANK, "assign entry=fsm!=LOOKUP ? now :", "assign entry="),
    "ram-forgets-written-line": (BANK, "if(mem_we) stored_r[x]<=1;", ""),
    # Routing between banks and cores.
    "probe-acknowledged-by-all-banks": (TOP, "pready[p] && sel==b;", "pready[p];"),
    "request-seen-by-wrong-bank": (TOP, "%BANKS)==b;", "%BANKS)<=b;"),
}
# Progress faults leave data intact, so only the formal lemmas judge them.
PROGRESS_MUTATIONS = {
    "unbounded-hold": (L1, "wire defer=HOLD!=0 && hold_left!=0 &&", "wire defer=HOLD!=0 &&"),
    "open-rider-set": (BANK, "ride_set=closed ? riders :", "ride_set="),
    "rider-left-behind": (BANK, "assign elig[g]=RIDE!=0 &&", "assign elig[g]=g!=0 && RIDE!=0 &&"),
    "lost-request": (BANK, "if(!rst && fsm==IDLE && any) rq_take[choice]=1;\n", "if(!rst && fsm==IDLE && any) rq_take[choice]=1;\n        if(!rst && fsm==UNBLOCK) rq_take[choice]=any;\n"),
    "stuck-bank": (BANK, "UNBLOCK: if(left==0) fsm<=IDLE;", "UNBLOCK: if(left==0 && !any) fsm<=IDLE;"),
    "fixed-priority-bank": (BANK, "c=(turn+i)%PORTS;", "c=i;"),
    "probe-always-loses": (L1, "!(core_turn && want_core)", "!want_core"),
    "endless-session": (BANK, "wire close=open && !riding && (left==0 ||", "wire close=open && !riding && ("),
    "session-round-never-ends": (BANK, "closed<=(ride_set & ~ride_bit)!=0;", "closed<=1;"),
    "session-ignores-other-lines": (BANK, "(left==0 || idle==0 || |rq_valid);", "(left==0 || idle==0);"),
}
