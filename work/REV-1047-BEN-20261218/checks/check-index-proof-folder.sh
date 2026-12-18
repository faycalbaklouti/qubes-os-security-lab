#!/bin/bash
set -eu
LANE=REV-1047-BEN-20261218
RUNS=/srv/qubes-lab/runs/completion-20261212
NAME=QubesOS__qubes-core-admin__1047-virt-mode
SRC=$RUNS/$LANE/proof-for-publish/$NAME
SCR=/srv/qubes-lab/runs/scratch-$LANE
URL=https://github.com/faycalbaklouti/qubes-os-security-lab.git
export GIT_LFS_SKIP_SMUDGE=1

echo "host: $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id), $(date -u +%Y-%m-%dT%H:%M:%SZ)"
test ! -e "$SCR"
mkdir -p "$SCR"
git clone -q --shared --no-checkout /srv/qubes-lab/tracker "$SCR/tracker"
cd "$SCR/tracker"
git remote set-url origin "$URL"
git fetch -q origin main
MAIN=$(git rev-parse origin/main)
REMOTE=$(git ls-remote "$URL" refs/heads/main | cut -f1)
echo "GitHub main (ls-remote): $REMOTE"
echo "origin/main in the clone: $MAIN"
test "$MAIN" = "$REMOTE"
git checkout -q --detach "$MAIN"
echo "scratch HEAD: $(git rev-parse HEAD)"
test -z "$(git status --porcelain)"

echo
echo "== copy as publish_proof.py does (its TRK pointed at this clone)"
python3 -B - "$SRC" "$NAME" "$SCR/tracker" <<'PY'
import importlib.util
import sys
src, name, trk = sys.argv[1:4]
spec = importlib.util.spec_from_file_location("publish_proof", "/srv/qubes-lab/runs/completion-20261212/publish_proof.py")
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
mod.TRK = trk
sys.argv = ["publish_proof.py", src, name]
mod.main()
PY

echo
echo "== row in proofs/README.md as proof_step.py and publish_and_push.py write it"
python3 -B - "$RUNS/JUDGE-QUEUE/items/REV-1047-BEN-pr1047-revision.json" "$NAME" "$SCR/tracker/proofs/README.md" <<'PY'
import json
import sys
item_path, name, readme = sys.argv[1:4]
item = json.load(open(item_path))
row = f'| {item["target"]} | {item["title"].replace("|", "/")} | see README | [README.md]({name}/README.md) |'
text = open(readme).read()
if f"{name}/" not in text:
    text = text.rstrip("\n") + "\n" + row + "\n"
    open(readme, "w").write(text)
print(row)
PY

echo
echo "== check_index.py before staging (the gate's order)"
python3 -B verification/maintainer-triage/check_index.py

git add -A
echo
echo "== staged: $(git diff --cached --name-only | wc -l) paths, outside proofs/$NAME/:"
git diff --cached --name-status | grep -v "proofs/$NAME/" || true
echo "guide copies staged: $(git diff --cached --name-only | grep -c 'inputs/qubes-core-admin.md' || true)"

echo
echo "== check_index.py with the folder staged"
python3 -B verification/maintainer-triage/check_index.py

echo
echo "== test_index.py (gate step 2)"
python3 -B -m pytest -q -p no:cacheprovider verification/maintainer-triage/test_index.py 2>&1 | tail -3

echo
echo "== secret_scan.py (gate step 3, after git add -A)"
python3 -B verification/maintainer-triage/secret_scan.py
