#!/bin/sh
# Replays the publisher's steps (apply docs.patch, git add -A, the tracker's gate checks) on a fresh clone. Pushes nothing.
# Usage: apply-test.sh <patch> <expected base sha>
set -e
export GIT_LFS_SKIP_SMUDGE=1
PATCH=$1
BASE=$2
T=/srv/lanes/FINDINGS-EXP-U42-A2/tmp/apply-repo
rm -rf "$T"
git clone -q --reference-if-able /srv/lanes/.tracker-ref.git ssh://aws/srv/qubes-lab/tracker "$T"
cd "$T"
git checkout -q "$BASE"
echo "scratch clone at $(git log --oneline -1)"
git apply --3way --whitespace=nowarn "$PATCH" 2>&1 | grep -v -E 'Falling back to direct application|should have been pointers|^\s+proofs/' || true
echo "status lines: $(git status --porcelain --untracked-files=all | wc -l)"
git add -A 2>&1 | grep -v -E 'should have been pointers|^\s+proofs/' || true
echo "staged: $(git diff --cached --name-only | wc -l)"
echo "png staged: $(git diff --cached --name-only -- '*.png' | wc -l)"
echo "png blobs as LFS pointers: $(for f in $(git diff --cached --name-only -- '*.png'); do git cat-file -p ":$f" | head -1; done | grep -c 'git-lfs.github.com/spec')"
echo "lfs objects stored: $(find .git/lfs/objects -type f 2>/dev/null | wc -l)"
python3 -B verification/maintainer-triage/check_index.py > ../check_index.out 2>&1 && echo CHECK_INDEX_OK || { echo CHECK_INDEX_FAIL; tail -20 ../check_index.out; }
python3 -m pytest -q -p no:cacheprovider verification/maintainer-triage/test_index.py > ../test_index.out 2>&1 && echo TEST_INDEX_OK || { echo TEST_INDEX_FAIL; tail -20 ../test_index.out; }
python3 -B verification/maintainer-triage/secret_scan.py > ../secret_scan.out 2>&1 && echo SECRET_SCAN_OK || { echo SECRET_SCAN_FAIL; tail -20 ../secret_scan.out; }
tail -2 ../secret_scan.out
