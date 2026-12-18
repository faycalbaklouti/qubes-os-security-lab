#!/bin/bash
set -u
LANE=/srv/lanes/DOCS-PATCHES-1-A2
S=$LANE/scratch
P=$LANE/deliver2/docs.patch
BASE=$(cat $LANE/deliver2/BASE.txt)
echo "date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "patch sha256: $(sha256sum < $P | cut -d' ' -f1)"
rm -rf "$S"
GIT_LFS_SKIP_SMUDGE=1 git clone -q --reference-if-able /srv/lanes/.tracker-ref.git ssh://aws/srv/qubes-lab/tracker "$S" 2>/dev/null
cd "$S" || exit 1
git -c advice.detachedHead=false checkout -q "$BASE"
git fetch -q origin 'refs/remotes/origin/main:refs/remotes/origin/main' 2>/dev/null || git update-ref refs/remotes/origin/main "$BASE"
echo "scratch HEAD: $(git rev-parse HEAD) (base $BASE), origin/main: $(git rev-parse origin/main)"
git apply --check "$P" && git apply "$P" && echo "git apply: ok"
git add -A
echo "staged files: $(git diff --cached --name-only | wc -l), untracked: $(git status --porcelain | grep -c '^??')"
echo
echo '$ python3 -B verification/maintainer-triage/check_index.py'
python3 -B verification/maintainer-triage/check_index.py 2>&1; echo "exit: $?"
echo
echo '$ python3 -B -m pytest -q -p no:cacheprovider verification/maintainer-triage/test_index.py'
python3 -B -m pytest -q -p no:cacheprovider verification/maintainer-triage/test_index.py 2>&1 | tail -5; echo "exit: ${PIPESTATUS[0]}"
echo
echo '$ python3 -B verification/maintainer-triage/secret_scan.py'
python3 -B verification/maintainer-triage/secret_scan.py 2>&1; echo "exit: $?"
echo
echo '$ qubes-issues URLs added by the patch (numbers), for the record'
grep '^+' "$P" | grep -v '^+++' | grep -oE 'https://github\.com/QubesOS/qubes-issues/issues/[0-9]+' | sed 's#.*/##' | sort -nu | tr '\n' ' '; echo
