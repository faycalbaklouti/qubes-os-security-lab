#!/bin/bash
# R1-254-REWORK: bundle and patch of the rework commit, checked in a fresh clone of upstream
set -eu
LD=/srv/qubes-lab/runs/completion-20261212/R1-254-REWORK
C=cda98ad40936f585141cd37eddcd58ad72deab1c
cd "$LD/src/qubes-core-admin-linux"
git checkout -q r1-keyring-v2
git branch -D am 2>/dev/null || true
test "$(git rev-parse r1-keyring-v2)" = "$C"
git status --short
rm -f "$LD"/254/*.bundle "$LD"/254/*.patch
git bundle create -q "$LD/254/qubes-core-admin-linux-254-keyring-v2.bundle" origin/main..r1-keyring-v2
git format-patch -q -1 r1-keyring-v2 -o "$LD/254/"
git bundle list-heads "$LD/254/qubes-core-admin-linux-254-keyring-v2.bundle"
d=$(mktemp -d)
git clone -q https://github.com/QubesOS/qubes-core-admin-linux.git "$d/c"
cd "$d/c"
git bundle verify "$LD/254/qubes-core-admin-linux-254-keyring-v2.bundle" 2>&1 | tail -n 1
git fetch -q "$LD/254/qubes-core-admin-linux-254-keyring-v2.bundle" r1-keyring-v2:fromBundle
git log --format='bundle: %H tree %T, author %an <%ae>, committer %cn <%ce>, signature %G?, parent %P' -1 fromBundle
git checkout -q -b fromPatch origin/main
git -c user.name=x -c user.email=x@invalid am -q "$LD"/254/0001-*.patch
echo "patch on origin/main $(git rev-parse origin/main): tree $(git rev-parse 'HEAD^{tree}')"
cd /
rm -rf "$d"
ls -la "$LD/254/"
