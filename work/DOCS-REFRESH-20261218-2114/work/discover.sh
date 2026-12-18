#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
T=/srv/qubes-lab/tracker
SINCE=2026-12-18T15:13:00Z
cd $T
echo "== HEAD"; git rev-parse HEAD; git rev-parse origin/main; git log -1 --format='%cI'
echo "== submissions.md commits since 14:00"
git log --since=2026-12-18T14:00Z --format='%h %cI %s' -- docs/submissions.md
echo "== proof folders added since"
git log --since=$SINCE --diff-filter=A --name-only --format='--%h %cI %s' -- proofs | grep -E '^(--|proofs/[^/]+/README.md$)'
echo "== findings/advisories/docs files touched since (all commits)"
git log --since=$SINCE --format='--%h %cI %s' --name-status -- advisories docs README.md SECURITY.md findings proofs/README.md 2>/dev/null | grep -v '^$' | head -200
echo "== judge queue done since"
find $R/JUDGE-QUEUE/done -newermt "$SINCE" -type f -printf '%TY-%Tm-%TdT%TH:%TM %p\n' | sort
echo "== judge queue held since"
find $R/JUDGE-QUEUE/held -newermt "$SINCE" -type f -printf '%TY-%Tm-%TdT%TH:%TM %p\n' | sort
echo "== judge queue items since"
find $R/JUDGE-QUEUE/items -newermt "$SINCE" -type f -printf '%TY-%Tm-%TdT%TH:%TM %p\n' | sort
echo "== judge queue claimed"
ls -la $R/JUDGE-QUEUE/claimed 2>/dev/null | head -30
echo "== STATUS files since"
find $R -maxdepth 2 -name STATUS -newermt "$SINCE" -printf '%TY-%Tm-%TdT%TH:%TM %p\n' | sort
echo "== snapshot taken_at"
python3 -c "import json;d=json.load(open('$R/GITHUB-SNAPSHOT/INDEX.json'));print(d.get('taken_at'), len(d.get('items', d) if isinstance(d,dict) else d))"
