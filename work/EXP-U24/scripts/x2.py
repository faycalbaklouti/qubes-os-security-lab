#!/usr/bin/env python3
import json, collections
W='/srv/exp-u24'
xs=json.load(open(W+'/xsa/xsa.json'))[0]['xsas']
cm=json.load(open(W+'/out/xsa-commits.json'))
base=cm['base']; master=cm['master']
def strong(m,n): return [c for c in m.get(str(n),[]) if c[3]=='strong']
def weak(m,n): return [c for c in m.get(str(n),[]) if c[3]=='weak']
rows=[]
for e in xs:
    if 'title' not in e: continue
    n=int(e['xsa'])
    if strong(base,n): continue
    projs=collections.Counter((f.get('project') or f.get('upstream') or 'other') for f in e.get('files',[]))
    rows.append((n,e['public_time'][:10],dict(projs),e['title'][:70],len(weak(base,n)),len(strong(master,n))))
for r in rows:
    if r[0]<509: print(r)
