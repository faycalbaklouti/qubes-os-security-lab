#!/usr/bin/env python3
import json
d=json.load(open('/srv/exp-u24/yum/summary.json'))
for repo,rows in d.items():
    print('===',repo)
    by={}
    for name,vr,arch,bt,ft in rows:
        if arch=='src': continue
        by.setdefault(name,[]).append((ft,vr,bt))
    for name in sorted(by):
        l=sorted(by[name])[-3:]
        print('   %-28s %s'%(name, ' | '.join('%s (file %s)'%(vr,ft) for ft,vr,bt in l)))
