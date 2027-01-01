"""Single-edit faults. Each site must occur exactly once in its file."""
L1, BANK = "dir_l1.sv", "dir_bank.sv"
MUTATIONS = {
    "accept-stale-putm": (BANK, "if(mine) begin", "if(1'b1) begin"),
    "drop-putm-data": (BANK, "mem[x]<=data; owned[x]<=0;", "owned[x]<=0;"),
    "forget-owner-as-sharer": (BANK, "(is_owned ? owner_bit : entry)|src_bit", "(is_owned ? 0 : entry)|src_bit"),
    "forget-new-sharer": (BANK, "(is_owned ? owner_bit : entry)|src_bit", "(is_owned ? owner_bit : entry)"),
    "skip-first-sharer-probe": (BANK, "(kind==GETM && entry[t/GRAIN])", "(kind==GETM && t!=0 && entry[t/GRAIN])"),
    "exclusive-with-sharers": (BANK, "(!is_owned && entry==0 && PROTOCOL!=0)", "(!is_owned && PROTOCOL!=0)"),
    "ignore-dirty-reply": (BANK, "gr_data<=merged; supplied_q<=1;", "supplied_q<=1;"),
    "lose-dirty-downgrade": (BANK, "if(kind==GETS) mem[x]<=merged;", ""),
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
    "rider-store-lost": (BANK, "end else if(rq_type[2*rider+:2]==GETM)\n", "end else if(1'b0)\n"),
    "upgrade-keeps-copy": (L1, "before it arrives.\n                    state[rset]<=I;", "before it arrives.\n                    if(!hit) state[rset]<=I;"),
    "rider-not-recorded": (BANK, "|(one<<(rider/GRAIN));", ";"),
    "reader-rides-on-exclusive": (BANK, "                        gr_state<=S;\n                        owned[x]<=0;", "                        owned[x]<=0;"),
    "rider-keeps-line": (BANK, "kind==GETM ? I : S;", "S;"),
}
# Progress faults leave data intact, so only the formal lemmas judge them.
PROGRESS_MUTATIONS = {
    "unbounded-hold": (L1, "wire defer=HOLD!=0 && hold_left!=0 &&", "wire defer=HOLD!=0 &&"),
    "open-rider-set": (BANK, "wire [PORTS-1:0] ride_set=closed ? riders : elig;", "wire [PORTS-1:0] ride_set=elig;"),
    "rider-left-behind": (BANK, "assign elig[g]=RIDE!=0 &&", "assign elig[g]=g!=0 && RIDE!=0 &&"),
    "lost-request": (BANK, "if(!rst && fsm==IDLE && any) rq_take[choice]=1;\n", "if(!rst && fsm==IDLE && any) rq_take[choice]=1;\n        if(!rst && fsm==UNBLOCK) rq_take[choice]=any;\n"),
    "stuck-bank": (BANK, "UNBLOCK: if(left==0) fsm<=IDLE;", "UNBLOCK: if(left==0 && !any) fsm<=IDLE;"),
    "fixed-priority-bank": (BANK, "c=(turn+i)%PORTS;", "c=i;"),
    "probe-always-loses": (L1, "!(core_turn && want_core)", "!want_core"),
}
