#!/bin/bash
# REV-1047-BEN-R2: unit tests of the revision in the CI container (localhost/qubes-ci-ca).
# usage: unit-r2.sh   (repo and log dir below)
set -u
S=<work dir>
REPO=$S/qca
LOG=$S/logs/unit
MAIN=$(git -C "$REPO" rev-parse origin/main)
PRHEAD=$(git -C "$REPO" rev-parse pr1047)
REV=$(git -C "$REPO" rev-parse rev-head)
mkdir -p "$LOG"
echo "main=$MAIN pr_head=$PRHEAD revision=$REV host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)" > "$LOG/info.txt"
podman run --rm localhost/qubes-ci-ca bash -c 'cat /etc/fedora-release; python3 --version; python3 -m pytest --version; black --version | head -1; python3 -m pylint --version | head -1; mypy --version' >> "$LOG/info.txt" 2>&1
run() {
    local src=$1; shift
    podman run --rm --network=none -v "$src":/src:z -w /src localhost/qubes-ci-ca bash -c \
        'mkdir -p /tmp/egg && python3 setup.py -q egg_info --egg-base /tmp/egg >/dev/null 2>&1; export PYTHONPATH=/tmp/egg:/src/test-packages:/opt/qubes-core-qrexec:$PYTHONPATH; timeout 3000 nice -n 10 python3 -m pytest -q -p no:cacheprovider -rfE '"$*"' 2>&1'
}
wt() {
    local d=$S/uq-$1
    [ -d "$d" ] || git -C "$REPO" worktree add -q --detach "$d" "$2"
    git -C "$d" checkout -q -f --detach "$2"
    echo "$d"
}
MODS="qubes/tests/devices_block.py qubes/tests/devices_pci.py qubes/tests/vm/adminvm.py"
# whole suite, revision
d=$(wt full-rev $REV)
(run "$d" qubes/tests --ignore=qubes/tests/integ | sed 's/\x1b\[[0-9;]*m//g' > "$LOG/suite-rev.raw"
 grep -E '^(FAILED|ERROR) ' "$LOG/suite-rev.raw" | sed 's/ - .*//' | sort > "$LOG/suite-rev.fails"
 echo "SUITE_DONE rev $(tail -n 1 $LOG/suite-rev.raw)" >> "$LOG/suite-rev.summary.txt") &
# modules at every commit
d=$(wt percommit $MAIN)
for c in $MAIN $(git -C "$REPO" rev-list --reverse $MAIN..$REV); do
    git -C "$d" checkout -q -f --detach $c
    out=$(run "$d" $MODS)
    echo "== $(git -C "$d" log -1 --format='%h %an: %s') : $(echo "$out" | tail -n 1)"
    echo "$out" | grep -E '^(FAILED|ERROR|SUBFAILED)' | sed 's/ - .*//' | head -12 | sed 's/^/     /'
done > "$LOG/modules-per-commit.log"
# the new tests against the code of each arm (test file always from the revision)
VIRT=$(git -C "$REPO" log --format=%H --grep='^vm/adminvm: add the virt_mode property' $MAIN..$REV)
NEW="qubes/tests/vm/adminvm.py::TC_00_AdminVM::test_002_property_virt_mode qubes/tests/vm/adminvm.py::TC_00_AdminVM::test_003_property_virt_mode_pvh"
d=$(wt arms $REV)
{
    for arm in main pr-head-uncached revision reverted; do
        case $arm in
            main) git -C "$d" checkout -q -f --detach $MAIN ;;
            pr-head-uncached) git -C "$d" checkout -q -f --detach $PRHEAD ;;
            revision) git -C "$d" checkout -q -f --detach $REV ;;
            reverted) git -C "$d" checkout -q -f --detach $REV
                      git -C "$d" revert --no-commit $VIRT > /dev/null ;;
        esac
        git -C "$d" checkout $REV -- qubes/tests/vm/adminvm.py
        echo "== arm $arm: code at $(git -C "$d" log -1 --format='%h %s')$( [ $arm = reverted ] && echo ' with that commit reverted')"
        run "$d" $NEW | grep -E '^(FAILED|ERROR|SUBFAILED|E  ) |passed|failed' | sed 's/ - .*//' | head -14
        git -C "$d" revert --quit 2> /dev/null
    done
    git -C "$d" checkout -q -f --detach $REV
} > "$LOG/four-arms.log" 2>&1
# lint as CI runs it, revision
d=$(wt lint-rev $REV)
podman run --rm --network=none -v "$d":/src:z -w /src localhost/qubes-ci-ca bash -c '
    export PYTHONPATH=/src/test-packages:/opt/qubes-core-qrexec
    black -l80 --check --diff qubes > /tmp/black.log 2>&1; e=$?
    tail -n 3 /tmp/black.log; echo "black (whole qubes/, as CI) exit=$e"
    python3 -m pylint qubes/vm/adminvm.py qubes/tests/vm/adminvm.py > /tmp/pylint.log 2>&1; e=$?
    grep -E "^qubes/|rated" /tmp/pylint.log | tail -n 12; echo "pylint exit=$e"
    mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes 2>&1 | tail -n 5; echo "mypy done"' > "$LOG/lint-rev.log" 2>&1
wait
echo UNIT_ALL_DONE
