
R=/srv/qubes-lab/runs/completion-20261212
python3 - <<'PY'
import json
S='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/'
for f in ['QubesOS__qubes-issues__11425.json','QubesOS__qubes-app-linux-split-ssh__3.json']:
    d=json.load(open(S+f))
    print('=====', f, d.get('state'), 'updated', d.get('updatedAt'))
    cs = d.get('comments'); cs = cs.get('nodes') if isinstance(cs, dict) else cs
    for c in cs or []:
        if (c.get('createdAt') or '') >= '2026-12-18T15:00':
            a=c.get('author'); a=a.get('login') if isinstance(a,dict) else a
            print('--', c.get('createdAt'), a, c.get('url'))
            print(c.get('body'))
    # last review/inline comments for split-ssh
    for rv in (d.get('reviews') or {}).get('nodes', []) if isinstance(d.get('reviews'), dict) else (d.get('reviews') or []):
        t=rv.get('submittedAt') or ''
        if t >= '2026-12-18T15:00': print('-- review', t, rv.get('state'), rv.get('body'))
PY
echo "===== CLOSE-PRIVLEAP11 lane dir"
ls -la $R/CLOSE-PRIVLEAP11-20261218/ $R/CLOSE-PRIVLEAP11-20261218/planned/
echo "===== planned close comment"; cat $R/CLOSE-PRIVLEAP11-20261218/planned/close-comment.md
echo; echo "===== SUMMARY.md"; head -c 7000 $R/CLOSE-PRIVLEAP11-20261218/SUMMARY.md
