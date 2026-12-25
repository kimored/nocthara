"""Espande il GDScript compatto (istruzioni in linea, ';') in blocchi leggibili e sintatticamente sicuri."""
import re,glob
KW=re.compile(r'^(static func|func|if|elif|else|for|while|match)\b'); PAT=re.compile(r'^(_|-?\d+|"[^"]*"|S\.\w+)(\s*,\s*("[^"]*"|-?\d+|S\.\w+))*\s*:')
def scan(s,d=0):
    """-> (posizioni ':' e ';' a profondità 0, inizio commento, profondità finale)"""
    q=None; col=[]; semi=[]; i=0; cm=-1
    while i<len(s):
        c=s[i]
        if q:
            if c=='\\': i+=1
            elif c==q: q=None
        elif c in '"\'': q=c
        elif c=='#': cm=i; break
        elif c in '([{': d+=1
        elif c in ')]}': d-=1
        elif d==0 and c==':' and s[i+1:i+2]!='=': col.append(i)
        elif d==0 and c==';': semi.append(i)
        i+=1
    return col,semi,cm,d
def stm(s,t,o):
    s=s.strip()
    if not s: return
    col,semi,_,_=scan(s)
    if KW.match(s) or PAT.match(s):
        if not col: o.append('\t'*t+s); return
        h,b=s[:col[0]+1],s[col[0]+1:].strip(); o.append('\t'*t+h)
        if b: stm(b,t+1,o)
        return
    lam=re.search(r'\bfunc\s*\(',s)
    if semi:
        a=s[:semi[0]]
        if lam and lam.start()<semi[0] and scan(a[lam.start():])[0]: o.append('\t'*t+s); return   # lambda in linea: resta com'è
        stm(a,t,o); stm(s[semi[0]+1:],t,o); return
    o.append('\t'*t+s)
for p in glob.glob('scripts/**/*.gd',recursive=True)+glob.glob('tools/*.gd'):
    L=open(p,encoding='utf-8').read().split('\n'); o=[]; dep=0; doc=False
    for l in L:
        if dep>0 or doc or l.count('"""')==1 or not l.strip() or l.strip().startswith('#'):
            if l.count('"""')%2: doc=not doc
            o.append(l)
            if not doc and not l.strip().startswith('#'): dep=scan(l,dep)[3]
            continue
        t=len(l)-len(l.lstrip('\t')); _,semi,cm,d=scan(l); r=[]; code=l if cm<0 else l[:cm]; stm(code,t,r)
        if cm>=0:
            if len(r)==1: r[0]+='  '+l[cm:].strip()
            else: r[0 if r[0].rstrip().endswith(':') else -1]+='  '+l[cm:].strip()
        o+=r; dep=d
    i=0                                   # intestazioni annidate sulla stessa riga: rientra il blocco che segue
    ind=lambda x:len(x)-len(x.lstrip('\t'))
    dep=0
    while i<len(o):
        x=o[i]
        if dep==0 and x.strip() and not x.strip().startswith('#'):
            col,semi,cm,d=scan(x); code=(x if cm<0 else x[:cm]).strip()
            if d==0 and code.endswith(':') and (KW.match(code) or PAT.match(code)):
                j=i+1
                while j<len(o) and not o[j].strip(): j+=1
                if j<len(o) and ind(o[j])<=ind(x):
                    k=ind(o[j]); sh=ind(x)+1-k
                    while j<len(o) and (not o[j].strip() or ind(o[j])>=k):
                        if o[j].strip(): o[j]='\t'*sh+o[j]
                        j+=1
        if x.strip() and not x.strip().startswith('#'): dep=scan(x,dep)[3]
        i+=1
    n='\n'.join(o)
    if n!='\n'.join(L): open(p,'w',encoding='utf-8',newline='\n').write(n); print('fix',p)
