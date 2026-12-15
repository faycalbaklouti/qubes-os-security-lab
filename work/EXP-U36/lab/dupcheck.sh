#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
T=/srv/qubes-lab/tracker
PAT='deferred|qubes\.Log|vm-log|sys-log|log-backend|vm-config|preload|CheckWithTemplate|apply_deferred|deferred-netvm|deferred-template'
echo "== submissions.md"
grep -n -i -E "$PAT" $T/docs/submissions.md | cut -c1-260 | head -60
echo "== JUDGE-QUEUE names"
for d in items claimed done held; do
  echo "-- $d: $(ls $R/JUDGE-QUEUE/$d 2>/dev/null | wc -l) files"
  grep -l -i -E "$PAT" $R/JUDGE-QUEUE/$d/* 2>/dev/null | head -40
done
echo "== tracker advisories / proofs / docs (file names with hits)"
grep -r -l -i -E "$PAT" $T/advisories $T/proofs $T/docs 2>/dev/null | head -60
echo "== GITHUB-SNAPSHOT"
python3 - <<'PY'
import json,re
R="/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/INDEX.json"
d=json.load(open(R))
print("taken_at", d.get("taken_at") if isinstance(d,dict) else None)
items=d.get("items",d) if isinstance(d,dict) else d
pat=re.compile(r"deferred|qubes\.Log|vm-log|sys-log|log-backend|vm-config|preload|CheckWithTemplate|template", re.I)
n=0
for it in items:
    if not isinstance(it,dict): continue
    n+=1
    t=it.get("title","")
    if pat.search(t):
        print(it.get("url"), "|", it.get("type"), "|", t)
print("total", n)
PY
