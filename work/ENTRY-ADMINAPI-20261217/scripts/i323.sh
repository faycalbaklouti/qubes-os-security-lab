
cd /srv/qubes-lab/runs/completion-20261212
echo "#### 11323 record"; head -c 6000 RESUBMIT-CODE-core-admin-w2a/issues/11323.md
echo; echo "#### snapshot entry for 11323"; ssh_none=1; ls GITHUB-SNAPSHOT/ | grep -i '11323' ; python3 - <<'PY'
import json
try:
    d=json.load(open('GITHUB-SNAPSHOT/QubesOS__qubes-issues__11323.json'))
    print(d.get('title'), d.get('state'), [l.get('name') if isinstance(l,dict) else l for l in d.get('labels',[])])
    for c in d.get('comments',[])[:12]:
        a=c.get('author') or c.get('user'); a=a.get('login') if isinstance(a,dict) else a
        print('---', a, (c.get('createdAt') or c.get('created_at')), (c.get('body') or '')[:700].replace('\n',' '))
except Exception as e: print('ERR', e)
PY
echo "#### FW lanes"; ls -d FW* L1b* 2>/dev/null | head -30
