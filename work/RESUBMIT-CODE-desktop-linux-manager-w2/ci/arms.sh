#!/bin/bash
# arms.sh: full CI on both revisions, then the three arms of each new test
# (base code with the new tests, the fix, the fix reverted). Runs on aws2.
W=/srv/lanes/RESUBMIT-CODE-desktop-linux-manager-w2/work
IMG=${IMG:-localhost/rcdlm-ci}
run() { podman run --rm -v $W:/w -e ONLY=${ONLY:-} -e TAIL=${TAIL:-25} $IMG bash /w/ci/ci.sh "$@"; }
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "image $IMG $(podman image inspect --format '{{.Id}}' $IMG | cut -c1-12)"
echo "core-admin-client $(git -C $W/core-admin-client rev-parse HEAD) core-qrexec $(git -C $W/core-qrexec rev-parse HEAD)"
declare -A FILE=([365]=qubes_config/widgets/gtk_utils.py [368]=qui/updater/progress_page.py)
declare -A TESTS=([365]="qubes_config/tests/test_gtk_utils.py::test_copy_to_global_clipboard" \
  [368]="qui/updater/tests/test_progress_page.py::test_details_follow_selection qui/updater/tests/test_progress_page.py::test_details_after_click_in_sorted_summary")
for n in 365 368; do
  wt=$W/wt$n; f=${FILE[$n]}
  echo; echo "################ PR $n: head $(git -C $wt rev-parse HEAD) tree $(git -C $wt rev-parse HEAD^{tree}) base $(git -C $wt rev-parse origin/main)"
  echo "=== full CI on the revision"
  TAIL=6 run wt$n
  echo "=== arm 1: code of main ($f from origin/main) with the new tests (expected: fail)"
  git -C $wt show origin/main:$f > $wt/$f
  ONLY=tests TAIL=8 run wt$n -k "copy_to_global_clipboard or details_follow_selection or details_after_click" -q
  echo "=== arm 2: the revision (expected: pass)"
  git -C $wt checkout -q HEAD -- $f
  ONLY=tests TAIL=4 run wt$n -k "copy_to_global_clipboard or details_follow_selection or details_after_click" -q
  echo "=== arm 3: the fix reverted (git revert of the production hunks only, expected: fail)"
  git -C $wt diff origin/main HEAD -- $f | git -C $wt apply -R
  git -C $wt diff --stat
  ONLY=tests TAIL=8 run wt$n -k "copy_to_global_clipboard or details_follow_selection or details_after_click" -q
  git -C $wt checkout -q HEAD -- $f
  echo "worktree clean again: $(git -C $wt status --porcelain | wc -l) changed files"
done
echo "== main for comparison: full CI on origin/main"
git -C $W/dlm checkout -q origin/main
[ -d $W/wtmain ] || git -C $W/dlm worktree add -q --detach $W/wtmain origin/main
git -C $W/wtmain checkout -q --detach origin/main && echo "main worktree at $(git -C $W/wtmain rev-parse HEAD)"
TAIL=6 run wtmain
echo "done $(date -u +%FT%TZ)"
