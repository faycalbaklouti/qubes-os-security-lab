#!/usr/bin/env python3
import concurrent.futures as cf
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import run_matrix as rm

jobs = int(sys.argv[1])
triples = [t.split(':') for t in sys.argv[2].split(',')]
path = f'{rm.W}/logs/results.json'
allres = json.load(open(path)) if os.path.exists(path) else {}
with cf.ThreadPoolExecutor(jobs) as ex:
    futs = {ex.submit(rm.run_one, t, x, int(k)): (t, x, k) for t, x, k in triples}
    for f in cf.as_completed(futs):
        t, x, k = futs[f]
        try:
            r = f.result()
        except Exception as e:
            r = dict(tag=t, test=x, rep=int(k), error=repr(e))
        allres[f'{t}__{x}__r{k}'] = r
        print(f"{t:6s} {x:12s} r{k} kasan={len(r.get('kasan', []))} uvccap={r.get('uvccap')} "
              f"isosg={[s[:70] for s in r.get('isosg', [])]} uaccap={r.get('uaccap')} "
              f"vhci={[v[-70:] for v in r.get('vhci_msgs', [])][:2]} err_compl={r.get('iso_err_completions', [])[:1]} "
              f"end={r.get('guest_end')} timed_out={r.get('timed_out')} t={r.get('seconds')} err={r.get('error')}", flush=True)
        json.dump(allres, open(path, 'w'), indent=1)
