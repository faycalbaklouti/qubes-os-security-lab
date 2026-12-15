#!/bin/bash
# EXP-U7: export per-finding patches (plain diffs against the named base) into the finding dirs.
set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-U7
cd $L/work
for b in main r43 4353; do
  case $b in main) base=$(git -C core-admin-main rev-parse --short HEAD); name=main-$base;; r43) base=$(git -C core-admin-r43 rev-parse --short HEAD); name=release4.3-$base;; 4353) name=v4.3.53;; esac
  ( cd core-admin-$b
    git diff -- qubes/api/misc.py qubes/tests/api_misc.py > $L/finding-01/patch/qubes-core-admin-$name-features-request-limit.patch
    git diff -- qubes/vm/dispvm.py qubes/vm/mix/dvmtemplate.py qubes/tests/vm/dispvm.py > $L/finding-02/patch/qubes-core-admin-$name-preload-features-default-dispvm.patch
    git apply --check -R $L/finding-01/patch/qubes-core-admin-$name-features-request-limit.patch
    git apply --check -R $L/finding-02/patch/qubes-core-admin-$name-preload-features-default-dispvm.patch )
done
wc -l $L/finding-0?/patch/*.patch
