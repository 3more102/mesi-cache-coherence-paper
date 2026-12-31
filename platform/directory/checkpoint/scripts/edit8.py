def sub(f,pairs):
    s=open(f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(f,'w').write(s)
sub('dir_bank.sv',[
("    RIDE=0\n","    RIDE=0,\n    // 1 reopens the bank right after the grant. That is safe only on an\n    // ordered response path, which this model has. 0 waits for the unblock.\n    ORDERED=0\n"),
("fsm<=kind==PUTM ? IDLE : UNBLOCK;","fsm<=kind==PUTM || ORDERED!=0 ? IDLE : UNBLOCK;"),
])
sub('mesi_directory.sv',[("GAP=0, RIDE=0\n","GAP=0, RIDE=0, ORDERED=0\n"),(".RIDE(RIDE)) bank(",".RIDE(RIDE),.ORDERED(ORDERED)) bank(")])
sub('tb_arch.sv',[("GAP=0, RIDE=0\n","GAP=0, RIDE=0, ORDERED=0\n"),("HOLD,GAP,RIDE)","HOLD,GAP,RIDE,ORDERED)"),
(" ride=%0d wl="," ride=%0d ordered=%0d wl="),
("GAP,RIDE,wl,seed,N*P,txns","GAP,RIDE,ORDERED,wl,seed,N*P,txns"),
("GAP,RIDE,wl,seed,think","GAP,RIDE,ORDERED,wl,seed,think"),
('$display("ROW,%0d,','$display("ROW,%0d,%0d,'),
("(ones(gr)-ones(rd))*(16+LB)","(ones(gr)-ones(rd))*((ORDERED!=0 ? 8 : 16)+LB)")])
sub('formal/run.py',[("GAP=0, RIDE=3)","GAP=0, RIDE=3, ORDERED=0)"),('HOLD GAP RIDE".split()','HOLD GAP RIDE ORDERED".split()'),
('".RIDE(RIDE)) bank(", ".RIDE(RIDE),.INDEX(b)) bank("','".ORDERED(ORDERED)) bank(", ".ORDERED(ORDERED),.INDEX(b)) bank("')])
sub('formal/matrix.py',[('"--HOLD 3", ','"--HOLD 3", "--ORDERED 1", '),('"--PORTS 4 --BANKS 2 --solver z3",','"--PORTS 4 --BANKS 2 --ORDERED 1", "--PORTS 4 --BANKS 2 --solver z3",'),('"--PORTS 8", ','"--PORTS 8", "--PORTS 8 --BANKS 2 --ORDERED 1", ')])
sub('verify.sh',[("        queue ARCH=2 P=32 BANKS=8 SETS=4 L=4","        queue ARCH=2 P=8 BANKS=4 SETS=4 L=2 A=6 ORDERED=1 WL=9 N=200 SEED=$seed GAPS=$gaps RIDE=3\n        queue ARCH=2 P=4 BANKS=2 SETS=2 L=2 A=5 ORDERED=1 HOP=3 WL=9 N=300 SEED=$seed GAPS=$gaps\n        queue ARCH=2 P=32 BANKS=8 SETS=4 L=4")])
s=open('sweep.py').read()
s=s.replace("hold,gap,ride,workload","hold,gap,ride,ordered,workload").replace("KEYS = FIELDS[:16]","KEYS = FIELDS[:17]").replace("GAP=0, RIDE=0)","GAP=0, RIDE=0, ORDERED=0)").replace('c["GAP"], c["RIDE"])','c["GAP"], c["RIDE"], c["ORDERED"])')
s=s.replace("dict(BANKS=b, RIDE=3)):","dict(BANKS=b, ORDERED=1), dict(BANKS=b, RIDE=3)):")
s=s.replace("dict(HOLD=32, GAP=2, RIDE=3), ","dict(HOLD=32, GAP=2, RIDE=3), dict(ORDERED=1), dict(ORDERED=1, RIDE=3), ")
open('sweep.py','w').write(s)
