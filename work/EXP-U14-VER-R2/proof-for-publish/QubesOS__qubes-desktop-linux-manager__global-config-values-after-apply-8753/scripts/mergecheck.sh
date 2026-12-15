#!/bin/bash
# mergecheck.sh: does the PR branch merge cleanly with each open pull request of its repository,
# and does it add any conflict that the PR doesn't already have against main?
W=/srv/lanes/EXP-U14-VER-R2/work
echo "## host: $(hostname) $(date -u +%FT%TZ)"
check() {
  local repo=$1 branch=$2; shift 2
  local G=$W/ctr-run/merge/$repo
  rm -rf $G; git clone -q $W/ctr-run/src/$repo $G; cd $G
  git branch -q -f main origin/main; git branch -q -f $branch origin/$branch
  git config user.name x; git config user.email x@x
  git fetch -q https://github.com/QubesOS/$repo.git $(for n in "$@"; do echo "+refs/pull/$n/head:refs/pr/$n"; done)
  echo "== $repo $branch ($(git rev-parse --short=8 $branch)) against open PRs: $*"
  for n in "$@"; do
    git checkout -q --detach main
    a=$(git merge --no-commit --no-ff -q refs/pr/$n >/dev/null 2>&1 && echo clean || git diff --name-only --diff-filter=U | tr '\n' ' '); git merge --abort 2>/dev/null; git reset -q --hard
    git checkout -q --detach $branch
    b=$(git merge --no-commit --no-ff -q refs/pr/$n >/dev/null 2>&1 && echo clean || git diff --name-only --diff-filter=U | tr '\n' ' '); git merge --abort 2>/dev/null; git reset -q --hard
    t=$(git diff --name-only main...refs/pr/$n | grep -c -x -F -f <(git diff --name-only main $branch))
    echo "   #$n: with main: ${a:-clean}; with the PR branch: ${b:-clean}; files shared with the PR branch: $t"
  done
}
check qubes-manager pr 486 485 484 483 481 480 475 474 473 464 460 458 451 424 396 322
check qubes-desktop-linux-manager pr 368 366 365 363 361 358 350 346 345 341 337 333 331 326 325 313 310 303 300 297 233 226
echo MERGECHECK_DONE
