#!/usr/bin/env python3
import json,sys
W='/srv/exp-u24'
adv=json.load(open(W+'/out/adv-sections.json'))
xs={int(e['xsa']):e for e in json.load(open(W+'/xsa/xsa.json'))[0]['xsas']}
for n in [int(a) for a in sys.argv[1:]]:
    a=adv[str(n)]
    print('#'*100); print('XSA-%d  %s  %s  CVE %s  v%s'%(n, xs[n]['public_time'], xs[n]['title'], ','.join(xs[n].get('cve',[])), xs[n].get('version')))
    for k in ['ISSUE DESCRIPTION','IMPACT','VULNERABLE SYSTEMS','MITIGATION','NOTE REGARDING LACK OF EMBARGO','NOTE CONCERNING LACK OF EMBARGO','CREDITS']:
        if k in a: print('--',k); print(a[k])
