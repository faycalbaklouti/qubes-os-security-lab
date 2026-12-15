#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/JQ-IF5/work
P=/srv/qubes-lab/runs/completion-20261212/IF5/artifacts/patches
mkdir -p $W && cd $W
echo "== boot $(cat /proc/sys/kernel/random/boot_id) $(hostname) $(date -u +%FT%TZ)"
[ -d cac ] || git clone -q https://github.com/QubesOS/qubes-core-admin-client.git cac
[ -d cal ] || git clone -q https://github.com/QubesOS/qubes-core-agent-linux.git cal
for pair in "cac:qubes-core-admin-client-9323" "cal:qubes-core-agent-linux-9582"; do
  d=${pair%%:*}; b=${pair#*:}
  echo; echo "######## $d <- $b.bundle"
  cd $W/$d
  git fetch -q origin
  git bundle verify $P/$b.bundle 2>&1 | tail -3
  git bundle list-heads $P/$b.bundle
  git fetch -q $P/$b.bundle 'refs/heads/*:refs/remotes/if5/*' 2>&1 | tail -2
  git branch -r | grep if5
  echo "origin/main: $(git rev-parse origin/main)  release4.3: $(git rev-parse origin/release4.3 2>/dev/null)"
  for r in $(git branch -r | grep if5); do
    echo "-- $r"; git log --format='%H%n  parent %P%n  author %an <%ae> %ad%n  committer %cn <%ce> %cd%n  sig: %G? %GK' -1 $r
    echo "  commits on top of origin/main: $(git rev-list --count origin/main..$r)  main commits since its base: $(git rev-list --count $r..origin/main)"
    git diff --stat origin/main...$r | tail -5
  done
  cd $W
done
