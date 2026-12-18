#!/bin/bash
# CI's lint jobs (black -l80 on qubes/, pylint qubes, mypy) in the CI container, on main and on the branch head.
# usage: lint.sh
set -u
S=/srv/lanes/PERF-QUBESD-STARTUP-20261217
REPO=$S/src/qubes-core-admin
LOG=$S/out/logs
for arm in main head; do
    c=fb2b66d8a11b8d11ded97decce978ce9b18c6f28
    [ $arm = head ] && c=$(git -C "$REPO" rev-parse perf-qubesd-startup)
    WT=$S/src/wt-lint-$arm
    [ -d "$WT" ] || git -C "$REPO" worktree add -q --detach "$WT" "$c"
    git -C "$WT" checkout -q -f --detach "$c"
    podman run --rm --network=none -v "$WT":/src:z -w /src localhost/qubes-ci-ca bash -c '
        export PYTHONPATH=/src/test-packages:/opt/qubes-core-qrexec
        black -l80 -v --diff --check --extend-exclude artifacts/ qubes > /tmp/black.log 2>&1; e=$?
        tail -2 /tmp/black.log; echo "black exit=$e"
        python3 -m pylint qubes > /tmp/pylint.log 2>&1; e=$?
        grep -E "^qubes/|rated" /tmp/pylint.log | tail -15; echo "pylint exit=$e"
        mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > /tmp/mypy.log 2>&1; e=$?
        tail -3 /tmp/mypy.log; echo "mypy exit=$e"' > "$LOG/lint-$arm.log" 2>&1
    echo "== lint $arm ($c)"; cat "$LOG/lint-$arm.log"
done
echo LINT_DONE
