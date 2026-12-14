#!/bin/bash
# usage: arms.sh <git dir> <base> <head> <out dir> <pytest args...>
# Three unit-test arms for a one-commit change (qubes-code-quality C4.2):
#   arm1  the base with only the head's test files added   -> the new test must fail
#   arm2  the head                                          -> it must pass
#   arm3  the head with its non-test files reverted to base -> it must fail again
# The arm trees are built with a scratch index, so no worktree is touched.
set -eu
git_dir=$1; base=$(git -C "$1" rev-parse "$2"); head=$(git -C "$1" rev-parse "$3"); out=$4; shift 4
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$out"
export GIT_DIR; GIT_DIR=$(git -C "$git_dir" rev-parse --absolute-git-dir)
export GIT_AUTHOR_NAME=arms GIT_AUTHOR_EMAIL=arms@localhost GIT_COMMITTER_NAME=arms GIT_COMMITTER_EMAIL=arms@localhost

tree_with() {
  local idx; idx=$(mktemp)
  GIT_INDEX_FILE=$idx git read-tree "$1"
  local from=$2; shift 2
  for f in "$@"; do
    if entry=$(git ls-tree "$from" -- "$f") && [ -n "$entry" ]; then
      GIT_INDEX_FILE=$idx git update-index --add --cacheinfo \
        "$(echo "$entry" | awk '{print $1}'),$(echo "$entry" | awk '{print $3}'),$f"
    else
      GIT_INDEX_FILE=$idx git update-index --force-remove -- "$f"
    fi
  done
  GIT_INDEX_FILE=$idx git write-tree
  rm -f "$idx"
}

mapfile -t tests < <(git diff --name-only "$base" "$head" | grep -E '(^|/)tests/' || true)
mapfile -t prod < <(git diff --name-only "$base" "$head" | grep -v -E '(^|/)tests/' || true)
arm1=$(git commit-tree "$(tree_with "$base" "$head" "${tests[@]}")" -p "$base" -m "arm1: base plus the head's tests")
arm3=$(git commit-tree "$(tree_with "$head" "$base" "${prod[@]}")" -p "$head" -m "arm3: head with non-test files reverted")
unset GIT_DIR
{
  echo "base $base"
  echo "head $head tree $(git -C "$git_dir" rev-parse "$head^{tree}")"
  echo "test files: ${tests[*]}"
  echo "non-test files: ${prod[*]}"
  echo "arm1 tree $(git -C "$git_dir" rev-parse "$arm1^{tree}")"
  echo "arm3 tree $(git -C "$git_dir" rev-parse "$arm3^{tree}")"
} | tee "$out/arms.txt"
for arm in "arm1 $arm1" "arm2 $head" "arm3 $arm3"; do
  read -r name commit <<< "$arm"
  echo "== $name ($commit): ./run-tests $*" | tee -a "$out/arms.txt"
  "$here/ci-run.sh" "$git_dir" "$commit" "$out/$name" "$@" | tee -a "$out/arms.txt"
  grep -E "^(FAILED|ERROR) |passed|failed" "$out/$name/tests.log" | tail -6 | tee -a "$out/arms.txt"
done
