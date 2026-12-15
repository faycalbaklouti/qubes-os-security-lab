#!/bin/bash
set -u
L=/srv/lanes/RESUBMIT-CODE-doc; cd $L/qubes-doc || exit 1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
names=""
for b in "$@"; do
  n=$(echo $b | tr / -); names="$names $n"
  git worktree remove --force $L/sphinx/wt-$n 2>/dev/null
  git worktree add -q --detach $L/sphinx/wt-$n $b || echo "worktree add failed for $b"
done
podman run --rm --network=host -v $L:$L docker.io/library/python:3.13 bash $L/scripts/ci-build-in-container.sh $names
echo "[[CI-BUILD-END $(date -u +%FT%TZ)]]"
