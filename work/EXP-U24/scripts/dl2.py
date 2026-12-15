#!/usr/bin/env python3
import json, os, time, urllib.request, concurrent.futures
from collections import Counter
W='/srv/exp-u24/xsa'
d=json.load(open(W+'/xsa.json'))[0]['xsas']
jobs=[]
for e in d:
    for f in e.get('files',[]):
        jobs.append(f['name'])
def get(name):
    dst=os.path.join(W,'files',name)
    if os.path.exists(dst) and os.path.getsize(dst)>0: return (name,'have')
    os.makedirs(os.path.dirname(dst),exist_ok=True)
    err=None
    for i in range(4):
        try:
            req=urllib.request.Request('https://xenbits.xen.org/xsa/'+name,headers={'User-Agent':'curl/8.5.0'})
            with urllib.request.urlopen(req,timeout=60) as r: data=r.read()
            open(dst+'.tmp','wb').write(data); os.rename(dst+'.tmp',dst)
            return (name,'ok')
        except Exception as ex:
            err=repr(ex); time.sleep(1+2*i)
    return (name,'FAIL '+err)
with concurrent.futures.ThreadPoolExecutor(4) as ex: res=list(ex.map(get,jobs))
print(Counter(r[1].split()[0] for r in res))
for r in res:
    if r[1].startswith('FAIL'): print(r)
print('DONE-DL',len(jobs))
