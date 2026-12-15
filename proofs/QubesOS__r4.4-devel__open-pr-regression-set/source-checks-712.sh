#!/bin/bash
# Whether main already has the change of QubesOS/qubes-core-agent-linux#712: the two files
# that the pull request adds, and the fstab line for the pacman key directory that it changes.
# Usage: source-checks-712.sh <directory holding the upstream clones>
# Read-only: no fetch, no checkout.
set -u
A=$1/qubes-core-agent-linux
echo "date=$(date -u +%FT%TZ)"
echo "### qubes-core-agent-linux origin/main $(git -C "$A" rev-parse --short=12 origin/main), last commit $(git -C "$A" log -1 --format=%cd --date=short origin/main)"
echo "### files that the pull request adds"
for f in archlinux/PKGBUILD.qubes-fix-pacman-keyring archlinux/PKGBUILD.qubes-pacman-keyring-wipe.hook; do
  if git -C "$A" cat-file -e "origin/main:$f" 2>/dev/null; then echo "present on origin/main: $f"; else echo "absent on origin/main: $f"; fi
done
echo "### archlinux/PKGBUILD.in on origin/main: the fstab line for the pacman key directory"
git -C "$A" show origin/main:archlinux/PKGBUILD.in | grep -n 'private-keys-v1.d'
