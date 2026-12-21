
import sys, json, os
sys.path.insert(0, '/srv/lanes/xenwave')
os.environ.setdefault('XENIDX_THREADS','4')
import numpy as np
import xenidx as X
idx = X.Index(X.INDEX)
enc = idx.encoder()
leads = json.load(open('/srv/lanes/XV-028/tmp/leadsq.json'))
out = open('/srv/lanes/XV-028/tmp/variants-raw.tsv','w')
out.write('lead\trun\trank\tscore\ttree\tpath\tfunction\tstart\tend\n')
K=12
for lead, spec, q1, q2 in leads:
    hits = idx.find(spec)
    vec = np.asarray(idx.vectors[[int(r['vector']) for r in hits]], dtype=np.float32).mean(0)
    vec /= np.linalg.norm(vec) or 1.0
    runs = [('similar', idx.rank(vec, 'r43', K))]
    qv = enc.encode([q1, q2], query=True)
    runs.append(('query1', idx.rank(qv[0], 'r43', K)))
    runs.append(('query2', idx.rank(qv[1], 'r43', K)))
    for name, hs in runs:
        for n,(s,r) in enumerate(hs,1):
            out.write(f"{lead}\t{name}\t{n}\t{s:.4f}\t{r['tree']}\t{r['path']}\t{r['function']}\t{r['start']}\t{r['end']}\n")
    out.flush()
    print('done', lead, flush=True)
out.close()
