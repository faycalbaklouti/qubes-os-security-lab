
import json, sys, collections, glob, os
base = sys.argv[1]
files = glob.glob(base + '/EXP-U23/**/*.jsonl', recursive=True)
print('files', files[:20])
c = collections.Counter(); ex = collections.defaultdict(list); keys=None
for f in files:
    for line in open(f, errors='ignore'):
        try: r = json.loads(line)
        except Exception: continue
        if keys is None: keys = list(r.keys())
        src = r.get('src') or r.get('source') or ''
        m = r.get('method') or r.get('m') or r.get('service') or ''
        if '.device.' in m and any(x in m for x in ('Attach','Assign')):
            k = (os.path.basename(f), src, m, str(r.get('outcome') or r.get('result') or r.get('status'))[:40])
            c[k] += 1
            if len(ex[k]) < 2: ex[k].append({kk: str(r.get(kk))[:120] for kk in r if kk not in ('stdout_b64',)})
print('keys', keys)
for k, v in sorted(c.items()): print(v, k, ex[k][:1])
