#!/bin/bash
set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/TRACKER-DOCS-20261214
cd "$LANE/tracker"
ID=(-c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com)
CI=verification/maintainer-triage/check_index.py
git reset -q
cp "$CI" "$LANE/check_index.final.py"
python3 - "$CI" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
s = s.replace("*range(11404, 11409), 11412, 11413, 3437, 10558, 11050, 11352, 11402}", "*range(11404, 11409)}", 1)
s = s.replace("github-issues-2026-12-14.json", "github-issues-2026-12-12.json", 1)
open(p, "w").write(s)
PY
git add tools/refresh_submissions.py docs/submissions.md "$CI"
git "${ID[@]}" commit -q -F "$LANE/msg1.txt"
cp "$LANE/check_index.final.py" "$CI"
git add -A
git "${ID[@]}" commit -q -F "$LANE/msg2.txt"
rm -f "$LANE/check_index.final.py"
git log --format='%h %an <%ae> / committer %cn | %s' -3
rm -rf "$LANE/wt1"
git worktree add -q "$LANE/wt1" HEAD~1
echo "== commit 1 alone:"
python3 -B "$LANE/wt1/$CI"
git worktree remove --force "$LANE/wt1"
echo "== commit 2 (HEAD):"
python3 -B "$CI"
git status --short | head -5
