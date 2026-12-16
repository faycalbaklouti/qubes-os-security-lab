#!/bin/bash
# ci366n.sh: CI as the repository runs it on each new commit of rv3/366n, the screenshot job, and the three arms of the new test
W=/srv/lanes/RESUBMIT-V3-desktop-linux-manager/tmp; IMG=localhost/rv3dlm-f41; B=rv3/366n
run() { podman run --rm -v $W:/w -e ONLY=${ONLY:-} -e TAIL=${TAIL:-4} $IMG bash /w/ci/ci.sh "$@"; }
shots() { podman run --rm -v $W:/w $IMG bash -c "cd /w/wtc && PYTHONPATH=/w/core-admin-client:/w/core-qrexec xvfb-run -a python3 -m pytest -p no:cacheprovider -q qubes_config/tests/test_screenshots.py 2>&1 | tail -n 2; echo screenshots exit=\${PIPESTATUS[0]}"; }
echo "host $(hostname) $(date -u +%FT%TZ) image $(podman image inspect --format '{{.Id}}' $IMG | cut -c1-12)"
echo "core-admin-client $(git -C $W/core-admin-client rev-parse --short HEAD) core-qrexec $(git -C $W/core-qrexec rev-parse --short HEAD)"
fix=$(git -C $W/dlm rev-parse $B~1); head=$(git -C $W/dlm rev-parse $B); prhead=$(git -C $W/dlm rev-parse $B~2)
echo "branch $B: PR head $prhead, fix $fix, head $head, tree $(git -C $W/dlm rev-parse $B^{tree})"
git -C $W/dlm worktree add -q --detach $W/wtc origin/main 2>/dev/null || true
for c in $fix $head; do
  git -C $W/wtc checkout -q --detach $c
  echo; echo "=== full CI on commit $(git -C $W/wtc log --oneline -1)"
  run wtc
  shots
done
K=test_emit_notification_escapes_body
echo; echo "=== arm 1: the PR head $prhead with the new test (expect fail)"
git -C $W/wtc checkout -q --detach $head; git -C $W/wtc diff $prhead $fix | git -C $W/wtc apply -R
ONLY=tests TAIL=8 run wtc -q -k $K
git -C $W/wtc checkout -q -- .
echo; echo "=== arm 2: the branch $head (expect pass)"
ONLY=tests TAIL=2 run wtc -q -k $K
echo; echo "=== arm 3: fix commit reverted on the branch (expect fail)"
git -C $W/wtc revert -n $fix >/dev/null && git -C $W/wtc diff --cached --stat | tail -1
ONLY=tests TAIL=8 run wtc -q -k $K
git -C $W/wtc revert --abort 2>/dev/null; git -C $W/wtc reset -q --hard; git -C $W/wtc checkout -q --detach $head
echo; echo "done $(date -u +%FT%TZ)"
