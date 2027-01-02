import sys,re
f,pat=sys.argv[1],re.compile(sys.argv[2]); ids={}; scope=[]; vals={}; hist={}; t=0
for l in open(f):
    w=l.split()
    if not w: continue
    if w[0]=='$scope': scope.append(w[2])
    elif w[0]=='$upscope': scope.pop()
    elif w[0]=='$var':
        n='.'.join(scope[1:]+[w[4]]); ids.setdefault(w[3],[]).append(n)
    elif l[0]=='#': t=int(l[1:])
    elif l[0]=='b': hist.setdefault(w[1],{})[t]=int(w[0][1:].replace('x','0'),2)
    elif l[0] in '01xz' : hist.setdefault(l[1:].strip(),{})[t]=l[0]
T=sorted({t for h in hist.values() for t in h})
for i,ns in ids.items():
    for n in ns:
        if pat.search(n):
            cur=None; out=[]
            for t in T:
                cur=hist.get(i,{}).get(t,cur); out.append(str(cur))
            print(n.ljust(40),' '.join(out))
