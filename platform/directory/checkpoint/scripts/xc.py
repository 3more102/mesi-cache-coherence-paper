import csv,random,subprocess,tempfile,os,concurrent.futures as cf
from pathlib import Path
d=Path('/frozen/platform/directory'); src=[l for l in subprocess.run(['bash','-c',f'cd {d}; . ./sources.sh; echo $SOURCES'],capture_output=True,text=True).stdout.split()]
raw=open('/tmp/sweep_final.csv').read().splitlines(); F=raw[0].split(',')
rows=[l.split(',') for l in raw[1:]]; random.seed(1)
small=[r for r in rows if int(r[1])<=8]; pick=random.sample(small,12)
M=dict(ARCH=0,P=1,BANKS=2,L=3,SETS=4,BUS=5,HOP=6,M=7,GRAIN=8,PROTO=9,HOLD=10,GAP=11,RIDE=12,ORDERED=13)
def one(r):
    f=tempfile.mktemp(); args=[f'-Ptb_arch.{k}={r[i]}' for k,i in M.items()]+['-Ptb_arch.CHECK=0','-Ptb_arch.N=1000']
    subprocess.run(['iverilog','-g2012','-s','tb_arch',*args,'-o',f,*src],cwd=d,check=True,capture_output=True)
    o=subprocess.run(['timeout','200','vvp','-n',f,f'+wl={r[14]}',f'+seed={r[15]}',f'+think={r[16]}'],capture_output=True,text=True).stdout
    os.unlink(f)
    g=[l for l in o.splitlines() if l.startswith('ROW,')]
    return r, g[0].split(',')[1:] if g else None
with cf.ThreadPoolExecutor(2) as p:
    ok=0
    for r,g in p.map(one,pick):
        same= g is not None and [float(x) for x in g]==[float(x) for x in r]
        ok+=same
        if not same: print('DIFF',r,g)
print('identical',ok,'of',len(pick))
