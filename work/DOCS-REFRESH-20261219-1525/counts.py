import re
t=open('/srv/lanes/DOCS-REFRESH-20261219-1525/tracker/advisories/UPSTREAM-STATUS.md').read().split('\n')
cur=None; n=0; claimed=None; heads=[]
def flush():
    if cur is not None: heads.append((cur, claimed, n))
for line in t:
    m=re.match(r'^(##|###) (.+) \((\d+)\)$', line)
    if m:
        flush(); cur=(m.group(1), m.group(2)); claimed=int(m.group(3)); n=0; continue
    if line.startswith('## ') or line.startswith('### '):
        flush(); cur=None; continue
    if cur and line.startswith('- '): n+=1
flush()
bad=0; sub={}; sec={}
for (lvl,name),c,n in heads:
    if lvl=='###':
        ok = c==n
        if not ok: bad+=1
        print(('OK ' if ok else 'BAD'), name, 'heading', c, 'bullets', n)
        st=name.split(': ',1)[1] if ': ' in name else name
        sub[st]=sub.get(st,0)+n
        pr=name.split(': ',1)[0]
        sec[pr]=sec.get(pr,0)+n
for (lvl,name),c,n in heads:
    if lvl=='##':
        if name=='Fixed upstream': print('fixed upstream heading', c, 'bullets', n); sub['fixed upstream']=n
        elif name in sec: print(('OK ' if sec[name]==c else 'BAD'), '##', name, 'heading', c, 'sum of subsections', sec[name])
print('per state:', sub, 'total', sum(sub.values()))
for line in t[4:13]: print(line)
print('BAD headings:', bad)
