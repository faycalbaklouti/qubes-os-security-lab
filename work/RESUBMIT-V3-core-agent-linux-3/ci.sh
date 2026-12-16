#!/bin/bash
# Run the repository's CI test and lint commands on one revision in the
# Fedora 44 CI container: ./run-tests, then CI's shellcheck line.
# usage: ci.sh <rev> <logfile>
set -u
rev=$1 log=$2
repo=/srv/lanes/RESUBMIT-V3-core-agent-linux-3/tmp/repo
wt=/srv/lanes/RESUBMIT-V3-core-agent-linux-3/tmp/wt-$(echo "$rev" | tr '/~^' '___')
git -C "$repo" worktree remove --force "$wt" 2>/dev/null
git -C "$repo" worktree add -q --detach "$wt" "$rev"
{
  echo "### rev $rev = $(git -C "$repo" rev-parse "$rev") tree $(git -C "$repo" rev-parse "$rev^{tree}")"
  podman run --rm --privileged -v "$wt":/src:Z -v "$repo/.git":"$repo/.git":Z -w /src localhost/rccal-ci-f44b bash -c '
    git config --global --add safe.directory "*"
    ./run-tests 2>&1 | grep -E "^(test_|Ran |OK|FAILED|FAIL:|ERROR:)|\.\.\. (ok|FAIL|ERROR|skipped)" | grep -v "\.\.\. ok$"
    echo "run-tests exit: ${PIPESTATUS[0]}"
    files=$(grep -l "^#!/bin/\(ba\)\?sh" $(git ls-files))
    echo "shellcheck files: $(echo $files | wc -w)"
    shellcheck -e SC1117 $files; echo "shellcheck exit: $?"'
} > "$log" 2>&1
git -C "$repo" worktree remove --force "$wt"
tail -n 12 "$log"
