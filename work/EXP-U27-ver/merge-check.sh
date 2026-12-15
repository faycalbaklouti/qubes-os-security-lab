#!/bin/bash
# EXP-U27-ver: do the two final commits merge cleanly with the open pull requests that touch the same files? (throwaway clones)
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver; W=$V/tmp-merge; L=$V/logs/open-pr-merge-check.log
rm -rf $W; mkdir -p $W
exec > $L 2>&1
echo "== $(date -u +%FT%TZ) merge check of the two final commits against open pull requests touching the same files"
one() { # repo bundle branch prs...
  local repo=$1 bundle=$2 branch=$3; shift 3
  git clone -q --no-checkout --shared /srv/qubes-lab/repos/$repo $W/$repo || return
  cd $W/$repo
  git remote add gh https://github.com/QubesOS/$repo.git
  git fetch -q $bundle $branch:mine && echo "$repo: commit under test $(git rev-parse mine) (parent $(git rev-parse mine~1))"
  for n in "$@"; do
    if git fetch -q gh pull/$n/head:pr$n 2>/dev/null; then
      base=$(git merge-base mine pr$n)
      out=$(git merge-tree --write-tree --name-only mine pr$n 2>&1); rc=$?
      if [ $rc = 0 ]; then echo "  #$n (head $(git rev-parse --short pr$n), merge base $(git rev-parse --short $base)): merges cleanly with the commit"
      else echo "  #$n (head $(git rev-parse --short pr$n)): CONFLICT"; echo "$out" | sed -n '2,12p' | sed 's/^/      /'; fi
    else echo "  #$n: could not fetch"; fi
  done
  cd $V
}
one qubes-core-admin $V/finding-01/patch/qubes-core-admin-expire-on-resume.bundle f1-main 999 939 970 871
one qubes-core-agent-linux $V/finding-02/patch/qubes-core-agent-linux-forwarding-waits-for-firewall.bundle u27v-f2-final 462 680
rm -rf $W
echo "== done $(date -u +%FT%TZ); throwaway clones removed"
