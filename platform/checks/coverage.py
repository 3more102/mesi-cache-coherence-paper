"""Instrument a temporary copy of the original independent scoreboard."""
from pathlib import Path
import subprocess as sp
import tempfile

root = Path(__file__).resolve().parents[2] / "reproduction"
rtl = (root / "rtl/mesi_multi.sv").read_text()
tb = (root / "tb/tb_protocol_scoreboard.sv").read_text()
# Observe full logical line identities. Reset must not earn invalidations.
tb = tb.replace("always @(posedge clk) begin", """
 integer bins_count[0:15], previous[0:PORTS-1][0:LINES-1];
 integer a,b,x,rd=0,rdx=0,forward=0,contended=0;
 initial for(integer n=0;n<16;n++) bins_count[n]=0;
 always @(posedge clk) begin
   if(!rst && $countones(req)>1 && |ready) contended++;
   if(!rst && dut.phase==2 && dut.left==1) begin
     if(!dut.wr) rd++;
     else if(!dut.match_peer[dut.owner] &&
       !(dut.state[dut.owner][dut.slot]==S &&
         dut.tags[dut.owner][dut.slot]==dut.line/4)) rdx++;
     if(|dut.match_peer) forward++;
   end
   #2;
   for(a=0;a<PORTS;a++) for(b=0;b<LINES;b++) begin
     x=holders[a][b];
     if(!rst && previous[a][b]!=x)
       bins_count[4*previous[a][b]+x]++;
     previous[a][b]=x;
   end
 end
 always @(posedge clk) begin
""").replace("  $finish;", """
  for(integer n=0;n<16;n++) begin
    if(n%4!=n/4 && ((n==6 || n==14) ? bins_count[n]!=0 : bins_count[n]==0))
      $fatal(1,"transition %d",n);
    if(bins_count[n]>0) $display("%s -> %s %0d",
       label_state(n/4),label_state(n%4),bins_count[n]);
  end
  if(!rd || !rdx || !forward || !contended) $fatal(1,"event coverage");
  $display("BusRd=%0d BusRdX=%0d peer_present_snoops=%0d contended_grants=%0d reset_evict=%0d reset_snoop=%0d",
    rd,rdx,forward,contended,evict_resets,snoop_resets);
  $finish;
""").replace("endmodule", """
 function automatic [7:0] label_state(input integer n);
 case(n)
  0: label_state="I";
  1: label_state="S";
  2: label_state="E";
  3: label_state="M";
 endcase
 endfunction
endmodule""")
controls = [
    ("peer retains invalid line", "wr ? I : S", "S"),
    ("lose adjacent word", "store_word=d;", "store_word=0;"),
    ("omit dirty forwarding", "refill=cache[peer][slot]", "refill=mem[line]"),
    ("writeback wrong tag", "mem[{tags[owner][slot],slot}]", "mem[line]"),
    ("discard exclusive store", "state[selected][in_set]<=M", "state[selected][in_set]<=E"),
    ("count one victim", "wr ? peer_count : 0", "wr && peer_count!=0"),
    ("rotate backwards", "turn<=selected==PORTS-1 ? 0 : selected+1", "turn<=selected"),
]
with tempfile.TemporaryDirectory() as d:
    path = Path(d)
    (path/"tb.sv").write_text(tb)
    def simulate(src):
        (path/"dut.sv").write_text(src)
        sp.run(["iverilog","-g2012","-s","protocol_scoreboard","-o","sim","dut.sv","tb.sv"],
               cwd=d,check=True)
        return sp.run(["vvp","sim"],cwd=d,text=True,capture_output=True,timeout=60)
    clean = simulate(rtl)
    print(clean.stdout,end="")
    clean.check_returncode()
    for name, old, new in controls:
        if rtl.count(old)!=1:
            raise ValueError(old)
        result=simulate(rtl.replace(old,new))
        if not result.returncode or " cycle=" not in result.stdout:
            raise RuntimeError((name,result.stdout,result.stderr))
        print("KILL",name,result.stdout.split("cycle=")[0].split()[-1])
    print("Detected",len(controls),"of",len(controls))
