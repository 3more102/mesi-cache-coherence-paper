import csv
from statistics import mean
from collections import defaultdict
D=defaultdict(dict)
for r in csv.DictReader(open('/tmp/sweep_final.csv')):
    D[tuple(int(r[k]) for k in "arch ports banks hop mem grain hold gap ride ordered workload think".split())][int(r['seed'])]=r
W={0:'priv',13:'padded',10:'stream',8:'capac',5:'unif',6:'90%priv',4:'prodcons',11:'hot95r',12:'hot80w',7:'migr',3:'false',2:'true',15:'upd+priv',14:'mixed'}
def R(n,o,f='cycles'):
    if n not in D or o not in D: return '   -  '
    return '%6.2f'%mean(float(D[o][s][f])/float(D[n][s][f]) for s in D[o])
for th in (0,4):
  print('think',th,'RIDE/dir, RIDE/ordered, RIDE/snoop, dir/snoop  at 2 4 8 16 32')
  for w,nm in W.items():
    row=[]
    for base in ('d','o','s'):
      for p in (2,4,8,16,32):
        b=p//2; n=(2,p,b,2,8,1,0,0,3,0,w,th); o={'d':(2,p,b,2,8,1,0,0,0,0,w,th),'o':(2,p,b,2,8,1,0,0,0,1,w,th),'s':(1,p,1,2,8,1,0,0,0,0,w,th)}[base]
        row.append(R(n,o))
      row.append('|')
    print('%-9s'%nm,*row)
