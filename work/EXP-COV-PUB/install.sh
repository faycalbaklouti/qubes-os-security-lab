#!/bin/sh
set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-COV-PUB
T=/srv/qubes-lab/tracker
cd "$T"
test "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)"
test -z "$(git status --porcelain)"
cp "$L/uncovered-territories-coverage-2026-12-12.md" docs/
cp "$L/not-sent.md" docs/not-sent-accounting-2026-12-12.md
cp "$L/README.md" README.md
cp "$L/new-snap.json" verification/maintainer-triage/github-issues-2026-12-12.json
python3 - <<'PY'
p = "verification/maintainer-triage/check_index.py"
s = open(p).read()
old = "*range(11371, 11401), 11403}"
assert s.count(old) == 1
s = s.replace(old, "*range(11371, 11401), 11403, *range(11404, 11409)}")
open(p, "w").write(s)
PY
python3 -B verification/maintainer-triage/check_index.py
pytest -q -p no:cacheprovider verification/maintainer-triage/test_index.py
git diff --stat
