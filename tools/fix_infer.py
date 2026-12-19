# Dev helper: converts ':=' to '=' on lines Godot reports as "Cannot infer the type".
import re,sys
log=sys.stdin.read().splitlines()
fixed=0
for i,l in enumerate(log):
    if 'Cannot infer the type' in l and i+1<len(log):
        var=re.search(r'"(\w+)"',l).group(1)
        m=re.search(r'res://(\S+):(\d+)',log[i+1])
        if not m: continue
        p,n=m.group(1),int(m.group(2))
        L=open(p).read().split('\n')
        new=re.sub(r'\b(var|const)\s+%s\s*:='%var, r'\1 %s ='%var, L[n-1],1)
        if new==L[n-1]:
            new=re.sub(r'\bfor\s+%s\s*:='%var,'for %s ='%var,L[n-1])
        if new!=L[n-1]: L[n-1]=new; fixed+=1; open(p,'w').write('\n'.join(L))
print('fixed',fixed)
