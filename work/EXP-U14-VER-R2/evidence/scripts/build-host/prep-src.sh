#!/bin/bash
set -eu
W=/srv/lanes/EXP-U14-VER-R2/work
S=$W/ctr-run/src
rm -rf $S && mkdir -p $S
export GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com

mk() {
  local repo=$1 pr=$2 tagbranch=$3 srcpaths=$4 testpaths=$5
  git init -q $S/$repo
  cd $S/$repo
  git fetch -q $W/repos/$repo "+refs/remotes/origin/main:refs/heads/main" "+$pr:refs/heads/pr" "+$tagbranch:refs/heads/pr-tag"
  git checkout -q -B testonly main
  git checkout -q pr -- $testpaths
  git -c commit.gpgsign=false commit -q -m "TEST ONLY (not for upstream): the PR's tests without the fix"
  git checkout -q -B pr-reverted pr
  git diff pr~1 pr -- $srcpaths | git apply -R
  git add -A
  git -c commit.gpgsign=false commit -q -m "TEST ONLY (not for upstream): the PR with its fix reverted, tests kept"
  echo "$repo main=$(git rev-parse --short=8 main) pr=$(git rev-parse --short=8 pr) pr-tag=$(git rev-parse --short=8 pr-tag) testonly=$(git rev-parse --short=8 testonly) pr-reverted=$(git rev-parse --short=8 pr-reverted)"
  echo "$repo tree(testonly)=$(git rev-parse --short=8 testonly^{tree}) tree(pr-reverted)=$(git rev-parse --short=8 pr-reverted^{tree})"
}

mk qubes-manager refs/remotes/run3/u14pr/strict-reset refs/remotes/run3/u14pr/strict-reset-r43 \
  "qubesmanager/settings.py" "qubesmanager/tests/test_vm_settings.py"
mk qubes-desktop-linux-manager refs/remotes/run3/u14pr/apply-values refs/remotes/run3/u14pr/apply-values-r43 \
  "qubes_config/global_config/basics_handler.py qubes_config/global_config/updates_handler.py" \
  "qubes_config/tests/test_basics_handler.py qubes_config/tests/test_update_handler.py"
