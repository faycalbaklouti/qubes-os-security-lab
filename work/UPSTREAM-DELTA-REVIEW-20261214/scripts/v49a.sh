#!/bin/bash
set -u
LANE=/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-REVIEW-20261214
WK=$LANE/work
mkdir -p $WK $LANE/vchan-49
if [ ! -d $WK/qubes-core-vchan-xen/.git ]; then git clone -q --no-hardlinks /srv/qubes-lab/repos/qubes-core-vchan-xen $WK/qubes-core-vchan-xen; fi
cd $WK/qubes-core-vchan-xen
git fetch -q https://github.com/QubesOS/qubes-core-vchan-xen.git '+refs/heads/main:refs/remotes/up/main' '+pull/49/head:refs/remotes/pr/49'
echo "up/main=$(git rev-parse --short=12 up/main) pr/49=$(git rev-parse --short=12 refs/remotes/pr/49)"
git checkout -q -B udr-49-candidate up/main
git -c user.name='faycalbaklouti' -c user.email='133955468+faycalbaklouti@users.noreply.github.com' cherry-pick refs/remotes/pr/49 2>&1 | tail -5
git status --short
git diff > $LANE/vchan-49/rebase-conflict.diff
echo "conflict diff: $(wc -l < $LANE/vchan-49/rebase-conflict.diff) lines"
grep -n '^<<<<<<<\|^=======\|^>>>>>>>' vchan/io.c vchan/libvchan_private.h vchan/init.c
wc -l vchan/io.c vchan/libvchan_private.h vchan/init.c
