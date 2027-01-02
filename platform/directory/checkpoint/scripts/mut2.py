import os; os.chdir('/proto/directory')
def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('mutations.py',[
('L1, BANK = "dir_l1.sv", "dir_bank.sv"','L1, BANK, TOP = "dir_l1.sv", "dir_bank.sv", "mesi_directory.sv"'),
('(BANK, "if(mine) begin", "if(1\'b1) begin")','(BANK, "wire mine=is_owned && entry[PW-1:0]==src;", "wire mine=kind==PUTM || (is_owned && entry[PW-1:0]==src);")'),
('(BANK, "mem[x]<=data; owned[x]<=0;", "owned[x]<=0;")','(BANK, "mem_we=1; mem_d=data; info_we=1;", "info_we=1;")'),
('(BANK, "if(kind==GETS) mem[x]<=merged;", "")','(BANK, "mem_we=1; mem_d=merged;", "")'),
('(BANK, "end else if(rq_type[2*rider+:2]==GETM)\\n", "end else if(1\'b0)\\n")','(BANK, "end else if(rq_type[2*rider+:2]==GETM) begin\\n                        joined", "end else if(1\'b0) begin\\n                        joined")'),
('kind==GETM ? I : S;", "S;"),\n}','''kind==GETM ? I : S;", "S;"),
    # Line sessions.
    "session-store-lost": (BANK, "idle<=LINGER;\\n                    if(rq_type[2*rider+:2]==GETM)", "idle<=LINGER;\\n                    if(1'b0)"),
    "session-requester-store-lost": (BANK, "gr_data[rq_word[(OFF+1)*src+:OFF+1]*DW+:DW]<=rq_value[DW*src+:DW];", ""),
    "session-requester-keeps-copy": (BANK, "hand ? M : stay ? I : !riding", "hand ? M : !riding"),
    "session-not-written-back": (BANK, "else if(close) mem_we=1;", ""),
    "session-keeps-old-owner": (BANK, "closed<=0;\\n                    owned[x]<=0;", "closed<=0;"),
    "handover-forgets-owner": (BANK, "closed<=0; riders<=0;\\n                    owned[x]<=1;", "closed<=0; riders<=0;"),
    "handover-names-wrong-owner": (BANK, "info_we=1; info_d=rider;", "info_we=1; info_d=src;"),
    "handover-without-store": (BANK, "(ride_set & ~ride_bit)==0 && rq_type[2*rider+:2]==GETM;", "(ride_set & ~ride_bit)==0;"),
    # Storage in RAM.
    "ram-reads-previous-request": (BANK, "wire [AW-OFF-1:0] next_line=rq_line[(AW-OFF)*choice+:AW-OFF];", "wire [AW-OFF-1:0] next_line=line;"),
    "ram-entry-not-forwarded": (BANK, "assign entry=fsm!=LOOKUP ? now :", "assign entry="),
    "ram-forgets-written-line": (BANK, "if(mem_we) stored_r[x]<=1;", ""),
    # Routing between banks and cores.
    "probe-acknowledged-by-all-banks": (TOP, "pready[p] && sel==b;", "pready[p];"),
    "request-seen-by-wrong-bank": (TOP, "%BANKS)==b;", "%BANKS)<=b;"),
}'''),
('"wire [PORTS-1:0] ride_set=closed ? riders : elig;", "wire [PORTS-1:0] ride_set=elig;"','"ride_set=closed ? riders :", "ride_set="'),
('"probe-always-loses": (L1, "!(core_turn && want_core)", "!want_core"),\n','''"probe-always-loses": (L1, "!(core_turn && want_core)", "!want_core"),
    "endless-session": (BANK, "wire close=open && !riding && (left==0 ||", "wire close=open && !riding && ("),
    "session-round-never-ends": (BANK, "closed<=(ride_set & ~ride_bit)!=0;", "closed<=1;"),
    "session-ignores-other-lines": (BANK, "(left==0 || idle==0 || |rq_valid);", "(left==0 || idle==0);"),
'''),
])
sub('mutants.py',[
("SEED=s, RIDE=3)\n           for g, s in ((0, 1), (1, 2), (0, 3))]","SEED=s, RIDE=3, **x)\n           for x in (dict(), dict(SESSION=20, LINGER=4, RAM=1), dict(SESSION=20, LINGER=4, ORDERED=1))\n           for g, s in ((0, 1), (1, 2), (0, 3))]"),
])
