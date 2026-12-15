#!/bin/bash
# usage: run-checks.sh <main|PR number>...
# CI's lint and the touched test modules on upstream main or on a revision's
# worktree, one after the other at low priority; logs go to out/ci/.
set -u
L=/srv/lanes/RESUBMIT-CODE-core-admin-w2d
OUT=$L/out/ci
MODS="qubes/tests/api_admin.py qubes/tests/ext_admin.py qubes/tests/ext_gui.py qubes/tests/backup.py"
mkdir -p $OUT
for n in "$@"; do
    if [ "$n" = main ]; then
        git -C $L/wt/main checkout -q --detach origin/main
        w=$L/wt/main
        label=main
    else
        w=$L/wt/$n
        label="revision of #$n"
    fi
    test -z "$(git -C $w status --porcelain --untracked-files=no)" || { echo "dirty tree: $w"; exit 1; }
    c=$(git -C $w rev-parse HEAD)
    t=$(git -C $w rev-parse 'HEAD^{tree}')
    log=$OUT/checks-${n/#[0-9]*/pr$n}-${c:0:8}.log
    nice -n 10 podman run --rm -e COMMIT=$c -e TREE=$t -v $w:/src -v $L/ci:/ci:ro -w /src \
        localhost/w2d-f41 bash /ci/checks-inner.sh "$label" $MODS > $log 2>&1
    echo "$log"
    grep -E '^### (20|black exit|pylint exit|mypy exit|run-tests exit)|passed|failed|Your code' $log
done
