#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
for f in RESUBMIT-CODE-core-agent-linux-w2b-711 RESUBMIT-CODE-core-admin-w2b-1017; do echo "== $f"; python3 -c "
import json,sys
d=json.load(open('$R/JUDGE-QUEUE/items/$f.json'))
for k,v in d.items():
    s=json.dumps(v) if not isinstance(v,str) else v
    print(k+':', s[:700])
"; done
python3 - <<'PY'
import json
d = json.load(open('/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution.json'))
for a in d['attribution']:
    if any(str(n) in a.get('url','') for n in range(11373, 11381)):
        print(a['url'].rsplit('/',1)[1], 'TEXT:', '; '.join('%s [%s] %s' % (t.get('model'), t.get('session_or_lane','')[:40], t.get('basis','')[:110]) for t in a['steps'].get('text', [])))
        print('   REVIEW:', '; '.join('%s %s' % (t.get('model'), t.get('basis','')[:80]) for t in a['steps'].get('review', [])))
PY
