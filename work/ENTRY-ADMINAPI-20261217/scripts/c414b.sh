
cd /srv/qubes-lab/runs/completion-20261212/CLOSE-11414
ls threads* 2>/dev/null | head; ls /srv/qubes-lab/runs/completion-20261212/CLOSE-11414/threads 2>/dev/null | head
python3 - <<'PY'
import json, glob, os
cands = glob.glob('**/*.json', recursive=True)
seen=set()
for f in cands:
    try: d=json.load(open(f))
    except Exception: continue
    def walk(x):
        if isinstance(x, dict):
            body = x.get('body'); author = x.get('author') or x.get('user')
            if isinstance(author, dict): author = author.get('login')
            if body and author in ('marmarek','ben-grande','HW42') and body[:80] not in seen:
                seen.add(body[:80]); print('=====', f, author, x.get('createdAt') or x.get('created_at')); print(body[:3000])
            for v in x.values(): walk(v)
        elif isinstance(x, list):
            for v in x: walk(v)
    walk(d)
PY
