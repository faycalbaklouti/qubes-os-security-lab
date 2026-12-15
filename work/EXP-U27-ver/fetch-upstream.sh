#!/bin/bash
# EXP-U27-ver: fetch current upstream main of the two repos into the lane dir (shared repos are only fetched, never checked out)
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver; mkdir -p $V/src $V/logs
exec > $V/logs/fetch-upstream.log 2>&1
echo "== $(date -u +%FT%TZ) $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
for r in qubes-core-admin qubes-core-agent-linux; do
  S=/srv/qubes-lab/repos/$r
  echo "--- $r: shared repo $S"
  git -C $S remote -v | head -2
  timeout 120 git -C $S fetch --quiet origin 2>&1 | tail -2
  if [ ! -d $V/src/$r/.git ]; then git clone --quiet --no-checkout $S $V/src/$r; fi
  git -C $V/src/$r remote set-url origin https://github.com/QubesOS/$r.git
  timeout 180 git -C $V/src/$r fetch --quiet --tags origin '+refs/heads/*:refs/remotes/origin/*' 2>&1 | tail -2
  echo "origin/main = $(git -C $V/src/$r rev-parse origin/main) $(git -C $V/src/$r log -1 --format='%cI %s' origin/main)"
  git -C $V/src/$r tag --sort=-creatordate | head -5 | tr '\n' ' '; echo
done
echo FETCH_DONE
