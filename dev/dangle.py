# finds "if a: x; if b: y" followed by an else/elif on the next line: GDScript gives that else to the inner if
import re,glob,sys
bad=0
def strip(t):
    u=re.sub(r'"(\\.|[^"\\])*"','""',t); u=re.sub(r"'(\\.|[^'\\])*'","''",u); return u.split('#')[0].rstrip()
def top(u): # drop everything inside brackets
    o='';d=0
    for c in u:
        if c in '([{': d+=1
        if d==0: o+=c
        if c in ')]}': d-=1
    return o
for f in sorted(glob.glob('src/*.gd')+glob.glob('dev/*.gd')):
    L=open(f,encoding='utf-8').read().split('\n')
    for i,l in enumerate(L[:-1]):
        ind=len(l)-len(l.lstrip('\t')); t=l.strip()
        j=i+1
        while j<len(L) and (not L[j].strip() or L[j].strip().startswith('#')): j+=1
        if j>=len(L): continue
        n=L[j]; ni=len(n)-len(n.lstrip('\t'))
        if ni!=ind or not re.match(r'(else|elif)\b',n.strip()): continue
        u=top(strip(t))
        first=re.match(r'(if|elif)\b',u)
        ifs=len(re.findall(r'(?:^|(?<=[:;]))\s*(?:if|elif)\b',u))
        if first and ifs>=2:
            bad+=1; print('%s:%d\n   %s\n   %s'%(f,i+1,t[:int(sys.argv[1]) if len(sys.argv)>1 else 400],n.strip()[:260]))
if bad: print(bad,'places'); sys.exit(1)
