import csv
from pathlib import Path
import matplotlib as mpl
mpl.use('Agg')
import matplotlib.pyplot as plt
p=Path(__file__).resolve().parent
with (p/'results/scaling.csv').open() as f:
 r=[{k:int(v) for k,v in e.items()} for e in csv.DictReader(f)]
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':10,'axes.spines.top':False,'axes.spines.right':False})
fig, ax=plt.subplots(figsize=(7.4,3.4),dpi=280)
fig.subplots_adjust(left=.115,right=.96,bottom=.19,top=.81)
ax.grid(axis='y',color='#D9E4EA');ax.set_axisbelow(True)
for n,c in ((2,'#21618C'),(4,'#AC451F')):
 for mode,layout,ls,mark in ((0,'separate lines','--','s'),(1,'shared line','-','o')):
  vals=[x for x in r if x['ports']==n and x['mode']==mode]
  ax.plot([x['bus_cycles'] for x in vals],[x['total_wait']/64 for x in vals],color=c,label=f'{n} ports, {layout}',linestyle=ls,marker=mark,lw=2)
ax.set(xlim=(.7,6.3),ylim=(0,22),xticks=[1,3,6],xlabel='Fixed bus service time (cycles)',ylabel='Mean arbitration wait (cycles)')
ax.legend(loc='lower center',bbox_to_anchor=(.5,1.02),ncol=2,frameon=False)
for ext in ('png','pdf','svg'):
 fig.savefig(p/'figures'/f'fig4_scaling.{ext}',facecolor='white')
