from pathlib import Path
import csv
import matplotlib as mpl
mpl.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch
from matplotlib.ticker import MultipleLocator
import numpy as np
root=Path(__file__).resolve().parent
results=root.parent/'baseline'/'results'
mpl.rcParams.update({'font.family':'DejaVu Sans','font.size':11,'axes.spines.top':False,'axes.spines.right':False,'axes.labelcolor':'#173046','text.color':'#173046','xtick.color':'#173046','ytick.color':'#173046','axes.edgecolor':'#698092','figure.dpi':260})
blue='#21618C'; teal='#08786F'; rust='#AE4C20'; gray='#4A5B6B'
def save(fig,name):
 for ext in ('png','pdf','svg'):
  fig.savefig(root/f'{name}.{ext}',facecolor='white')
 plt.close(fig)
def rows(name):
 with (results/name).open() as f:
  return [{k:int(v) for k,v in r.items()} for r in csv.DictReader(f)]
fig,ax=plt.subplots(figsize=(7.4,3.45)); fig.subplots_adjust(0,0,1,1)
ax.set(xlim=(0,12),ylim=(0,6.1));ax.axis('off')
def box(x,y,w,h,title,subtitle,face,border):
 ax.add_patch(FancyBboxPatch((x,y),w,h,boxstyle='round,pad=0.07,rounding_size=0.13',facecolor=face,edgecolor=border,linewidth=1.25))
 ax.text(x+w/2,y+h*.64,title,ha='center',va='center',fontsize=11,fontweight='bold')
 ax.text(x+w/2,y+h*.25,subtitle,ha='center',va='center',fontsize=9.4)
def arrow(p,q,double=True):
 ax.add_patch(FancyArrowPatch(p,q,arrowstyle='<|-|>' if double else '-|>',mutation_scale=11,linewidth=1.22,color='#52697C'))
ax.add_patch(FancyBboxPatch((.20,.14),11.6,4.58,boxstyle='round,pad=.07,rounding_size=.16',facecolor='#F7FAFC',edgecolor='#A8BCCB',linewidth=1.0,linestyle='--'))
ax.text(.39,.31,'RTL DUT  •  mesi_pair',fontsize=9.3,fontweight='bold')
box(.45,5.03,4.50,.89,'Testbench interface 0','Blocking request and response','#EAF2F8','#4D7290')
box(7.05,5.03,4.50,.89,'Testbench interface 1','Blocking request and response','#EAF2F8','#4D7290')
box(2.45,3.51,7.10,.94,'Round-robin request arbiter','At most one accepted request in flight','#E6F3F8','#4D7290')
box(4.31,2.12,3.38,.94,'Snoop / bus controller','Ownership, fill, write-back','#E6F5F1','#51857D')
box(.55,2.12,3.12,.94,'Private L1 cache 0','4 sets · 2 × 32-bit words/line','#EBF2F8','#4D7290')
box(8.33,2.12,3.12,.94,'Private L1 cache 1','4 sets · 2 × 32-bit words/line','#EBF2F8','#4D7290')
box(4.38,.68,3.24,.91,'Shared backing memory','64 × 32-bit words','#F7ECDF','#A17153')
arrow((3.20,4.96),(3.20,4.53));arrow((8.80,4.96),(8.80,4.53));arrow((6,3.46),(6,3.12))
arrow((3.74,2.59),(4.25,2.59));arrow((7.75,2.59),(8.27,2.59));arrow((6,2.05),(6,1.65))
ax.text(7.91,1.24,'Local hits complete\nwithout a bus phase.',fontsize=9.7,va='center')
save(fig,'fig1_architecture')
b=rows('burst_sweep.csv')
fig,ax=plt.subplots(figsize=(7.4,3.36));fig.subplots_adjust(left=.112,right=.965,top=.81,bottom=.185)
ax.set_axisbelow(True);ax.grid(axis='y',color='#D9E4EA',linewidth=.65)
for l,c,marker in [(1,teal,'o'),(3,blue,'s'),(6,rust,'^')]:
 a=sorted((r for r in b if r['bus_cycles']==l and r['y']==1),key=lambda x:x['burst_size'])
 ax.plot(range(5),[r['window_cycles'] for r in a],'-',lw=2,marker=marker,ms=5.5,color=c,label=f'Same line, L={l}')
 assert [r['window_cycles'] for r in b if r['bus_cycles']==l and r['y']==2]==[32]*5
ax.axhline(32,color=gray,ls='--',lw=1.5,label='Separate lines, all L')
ax.set(xticks=range(5),xticklabels=[1,2,4,8,16],ylim=(0,240),xlim=(-.18,4.16),xlabel='Consecutive stores per writer turn',ylabel='Cycles for 32 stores')
ax.yaxis.set_major_locator(MultipleLocator(50))
ax.legend(loc='lower center',bbox_to_anchor=(.50,1.035),ncol=2,frameon=False,fontsize=9.2,columnspacing=1.8)
ax.annotate('125',(.0,125),xytext=(9,-12),textcoords='offset points',color=blue,fontsize=9.2)
ax.annotate('35',(4,35),xytext=(-4,12),textcoords='offset points',ha='center',color=blue,fontsize=9.2)
save(fig,'fig2_burst_latency')
c=rows('contention.csv')
fig,ax=plt.subplots(figsize=(7.4,3.31));fig.subplots_adjust(left=.115,right=.968,top=.82,bottom=.185)
ax.set_axisbelow(True);ax.grid(axis='y',color='#D9E4EA',linewidth=.65)
for j,l in enumerate((1,3,6)):
 for yy,off in ((1,-.18),(2,.18)):
  r=next(r for r in c if r['bus_cycles']==l and r['y']==yy)
  w=r['total_wait']/r['requests']; s=r['total_service']/r['requests']; x=j+off
  ax.bar(x,w,.31,color=blue,label='Arbitration wait' if j==0 and yy==1 else None)
  ax.bar(x,s,.31,bottom=w,color='#8FC8BD',edgecolor=teal,linewidth=.65,hatch='//',label='Accepted service' if j==0 and yy==1 else None)
  ax.text(x,w+s+.19,f'{w+s:.2f}',ha='center',fontsize=9.3)
  ax.text(x,-.48,'Same' if yy==1 else 'Separate',ha='center',va='top',fontsize=8.5,clip_on=False)
ax.set(xticks=range(3),xticklabels=['L=1','L=3','L=6'],xlim=(-.55,2.55),ylim=(0,14.4),ylabel='Mean cycles per request')
ax.tick_params(axis='x',length=0,pad=18)
ax.legend(loc='lower center',bbox_to_anchor=(.50,1.02),ncol=2,frameon=False,fontsize=10)
save(fig,'fig3_contention_latency')
