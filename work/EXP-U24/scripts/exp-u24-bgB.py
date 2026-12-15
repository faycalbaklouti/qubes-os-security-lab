#!/usr/bin/env python3
import json, os, sys, time, urllib.request, concurrent.futures
W='/srv/exp-u24/xsa'
d=json.load(open(W+'/xsa.json'))[0]['xsas']
jobs=[]
for e in d:
    n=int(e['xsa'])
    if 'title' in e:
        jobs.append(('advisory-%d.txt'%n, 'adv/advisory-%d.txt'%n))
    for f in e.get('files',[]):
        if n>=440 or f.get('project')=='Linux' or f.get('upstream')=='Linux':
            jobs.append((f['name'], 'files/'+f['name']))
def get(job):
    name,dst=job
    dst=os.path.join(W,dst)
    if os.path.exists(dst) and os.path.getsize(dst)>0: return (name,'have')
    os.makedirs(os.path.dirname(dst),exist_ok=True)
    url='https://xenbits.xen.org/xsa/'+name
    err=None
    for i in range(4):
        try:
            req=urllib.request.Request(url,headers={'User-Agent':'curl/8.5.0'})
            with urllib.request.urlopen(req,timeout=60) as r:
                data=r.read()
            with open(dst+'.tmp','wb') as fh: fh.write(data)
            os.rename(dst+'.tmp',dst)
            return (name,'ok')
        except Exception as ex:
            err=repr(ex); time.sleep(1+i*2)
    return (name,'FAIL '+err)
res=[]
with concurrent.futures.ThreadPoolExecutor(4) as ex:
    for r in ex.map(get,jobs): res.append(r)
from collections import Counter
print(Counter(r[1].split()[0] for r in res))
for r in res:
    if r[1].startswith('FAIL'): print(r)
print('DONE-B', len(jobs))
