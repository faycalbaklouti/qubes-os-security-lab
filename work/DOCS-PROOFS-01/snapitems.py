import json,sys,os
os.chdir('/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT')
items = sys.argv[1:]
def short(s,n=600):
    s = (s or '').replace('\r','')
    return s if len(s)<=n else s[:n]+' [...]'
for it in items:
    f = it + '.json'
    if not os.path.exists(f):
        print('#### MISSING', f); continue
    d = json.load(open(f))
    print('####', it)
    print('keys:', sorted(d.keys()))
    for k in ('url','type','title','state','isDraft','merged','mergedAt','closedAt','createdAt','updatedAt','headRefOid','baseRefName','headRefName','mergeable','reviewDecision'):
        if k in d: print('  ', k, ':', d[k])
    labs = d.get('labels')
    if labs: print('   labels:', [l.get('name') if isinstance(l,dict) else l for l in (labs.get('nodes') if isinstance(labs,dict) else labs)])
    cm = d.get('commits')
    if cm:
        nodes = cm.get('nodes') if isinstance(cm,dict) else cm
        for c in nodes[-3:]:
            cc = c.get('commit', c)
            print('   commit:', cc.get('oid'), short(cc.get('messageHeadline') or cc.get('message'),100))
    for key in ('comments','reviews'):
        v = d.get(key)
        if not v: continue
        nodes = v.get('nodes') if isinstance(v,dict) else v
        print('  ', key, len(nodes))
        for c in nodes:
            a = c.get('author'); a = a.get('login') if isinstance(a,dict) else a
            print('     -', a, c.get('createdAt') or c.get('submittedAt'), c.get('state',''), '|', short(c.get('body'),500).replace('\n',' / '))
            ic = c.get('comments')
            if ic:
                inodes = ic.get('nodes') if isinstance(ic,dict) else ic
                for x in inodes:
                    xa = x.get('author'); xa = xa.get('login') if isinstance(xa,dict) else xa
                    print('         inline', xa, x.get('path'), '|', short(x.get('body'),300).replace('\n',' / '))
    print('   body:', short(d.get('body'),700).replace('\n',' / '))
    print()
