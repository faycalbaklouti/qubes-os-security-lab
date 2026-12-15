#!/bin/sh
# Copies the publisher's steps (docs_publish.py + gate-commit-push.py up to the commit) on a scratch clone. Pushes nothing.
set -e
T=/srv/qubes-lab/runs/completion-20261212/FINDINGS-EXP-U42/tmp-apply
rm -rf "$T/repo"
GIT_LFS_SKIP_SMUDGE=1 git clone -q --shared /srv/qubes-lab/tracker "$T/repo"
cd "$T/repo"
echo "scratch clone at $(git log --oneline -1)"
git apply --3way --whitespace=nowarn "$T/docs.patch" 2>&1 | grep -v 'Falling back to direct application' || true
echo "status lines: $(git status --porcelain | wc -l)"
git add -A 2>&1 | grep -v -E 'should have been pointers|^\s+proofs/' || true
echo "staged: $(git diff --cached --name-only | wc -l)"
echo "png blobs as LFS pointers: $(for f in $(git diff --cached --name-only -- '*.png'); do git cat-file -p ":$f" | head -1; done | grep -c 'git-lfs.github.com/spec')"
echo "lfs objects stored: $(find .git/lfs/objects -type f 2>/dev/null | wc -l)"
python3 -B verification/maintainer-triage/check_index.py > "$T/check_index.out" 2>&1 && echo CHECK_INDEX_OK || { echo CHECK_INDEX_FAIL; tail -20 "$T/check_index.out"; }
pytest -q -p no:cacheprovider verification/maintainer-triage/test_index.py > "$T/test_index.out" 2>&1 && echo TEST_INDEX_OK || { echo TEST_INDEX_FAIL; tail -20 "$T/test_index.out"; }
python3 -B verification/maintainer-triage/secret_scan.py > "$T/secret_scan.out" 2>&1 && echo SECRET_SCAN_OK || { echo SECRET_SCAN_FAIL; tail -20 "$T/secret_scan.out"; }
