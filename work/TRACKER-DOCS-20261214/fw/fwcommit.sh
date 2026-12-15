#!/bin/bash
set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/TRACKER-DOCS-20261214
C="$LANE/tracker"
ID=(-c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com)
P=proofs/QubesOS__qubes-issues__11352
cd "$C"
git checkout -q -B fwfix origin/main
test -z "$(git status --short)"
git show "HEAD:$P/README.md" > "$LANE/readme-second.md"
git -C /srv/qubes-lab/tracker archive b9d14f2 "$P" | tar -x -C "$C"
python3 "$LANE/fw/compose.py" "$C" "$LANE"
git add "$P"
git "${ID[@]}" commit -q -F "$LANE/fw/msgA.txt"
cp -r "$LANE/fw/stage/." "$C/"
python3 "$LANE/fw/note.py" "$C"
git add -A
git "${ID[@]}" commit -q -F "$LANE/fw/msgB.txt"
rm -f "$LANE/readme-second.md"
git log --format='%h %an | %cn | %s' -3
git show --stat --format= HEAD~1 | tail -2
git show --stat --format= HEAD | tail -12
python3 -B verification/maintainer-triage/check_index.py
git status --short | head -3
