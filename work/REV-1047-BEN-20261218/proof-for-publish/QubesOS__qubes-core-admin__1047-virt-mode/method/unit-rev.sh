#!/bin/bash
# REV-1047-BEN: unit tests of the revision in the CI container (localhost/qubes-ci-ca), as unit-qubes.sh of the
# earlier proof did them: per-commit modules, the new test's four arms, the whole suite (PR head and revision), lint.
# usage: unit-rev.sh <revision-head>
set -u
S=<work dir>/tmp
REPO=$S/core-admin
LOG=$S/logs/unit
MAIN=$(git -C "$REPO" rev-parse origin/main)
PRHEAD=$(git -C "$REPO" rev-parse origin/pr1047)
FIXED=2e931e945edd7c43477793db6e6a3d280517f8f2
REV=$(git -C "$S/wt-rev" rev-parse "$1")
mkdir -p "$LOG"
echo "main=$MAIN pr_head=$PRHEAD revision=$REV host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)" > "$LOG/info.txt"
podman run --rm localhost/qubes-ci-ca bash -c 'cat /etc/fedora-release; python3 --version; python3 -m pytest --version; black --version | head -1; python3 -m pylint --version | head -1; mypy --version' >> "$LOG/info.txt" 2>&1

run() {  # run <worktree> <pytest args...>
    local src=$1; shift
    podman run --rm --network=none -v "$src":/src:z -w /src localhost/qubes-ci-ca bash -c \
        'mkdir -p /tmp/egg && python3 setup.py -q egg_info --egg-base /tmp/egg >/dev/null 2>&1; export PYTHONPATH=/tmp/egg:/src/test-packages:/opt/qubes-core-qrexec:$PYTHONPATH; timeout 3000 nice -n 10 python3 -m pytest -q -p no:cacheprovider -rfE '"$*"' 2>&1'
}
wt() {  # wt <name> <commit>
    local d=$S/uq-$1
    [ -d "$d" ] || git -C "$S/wt-rev" worktree add -q --detach "$d" "$2"
    git -C "$d" checkout -q -f --detach "$2"
    echo "$d"
}
MODS="qubes/tests/devices_block.py qubes/tests/devices_pci.py qubes/tests/vm/adminvm.py"

# whole suite, PR head and revision (background)
for arm in prhead rev; do
    c=$PRHEAD; [ $arm = rev ] && c=$REV
    d=$(wt full-$arm $c)
    (run "$d" qubes/tests --ignore=qubes/tests/integ | sed 's/\x1b\[[0-9;]*m//g' > "$LOG/suite-$arm.raw"
     grep -E '^(FAILED|ERROR) ' "$LOG/suite-$arm.raw" | sed 's/ - .*//' | sort > "$LOG/suite-$arm.fails"
     echo "SUITE_DONE $arm $(tail -n 1 $LOG/suite-$arm.raw)") &
done

# modules at every commit
d=$(wt percommit $MAIN)
for c in $MAIN $(git -C "$S/wt-rev" rev-list --reverse $MAIN..$REV); do
    git -C "$d" checkout -q -f --detach $c
    out=$(run "$d" $MODS)
    echo "== $(git -C "$d" log -1 --format='%h %an: %s') : $(echo "$out" | tail -n 1)"
    echo "$out" | grep -E '^(FAILED|ERROR|SUBFAILED)' | sed 's/ - .*//' | head -12 | sed 's/^/     /'
done > "$LOG/modules-per-commit.log"
cat "$LOG/modules-per-commit.log"

# the new test against the code of each arm (test file always from the revision)
VIRT=$(git -C "$S/wt-rev" log --format=%H --grep='^vm/adminvm: add the virt_mode property' $MAIN..$REV)
NEW=qubes/tests/vm/adminvm.py::TC_00_AdminVM::test_002_property_virt_mode
d=$(wt arms $REV)
{
    for arm in main fixed-pv revision reverted; do
        case $arm in
            main) git -C "$d" checkout -q -f --detach $MAIN ;;
            fixed-pv) git -C "$d" checkout -q -f --detach $FIXED ;;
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
cat "$LOG/four-arms.log"

# lint as CI runs it, PR head and revision
for arm in prhead rev; do
    c=$PRHEAD; [ $arm = rev ] && c=$REV
    d=$(wt lint-$arm $c)
    podman run --rm --network=none -v "$d":/src:z -w /src localhost/qubes-ci-ca bash -c '
        export PYTHONPATH=/src/test-packages:/opt/qubes-core-qrexec
        black -l80 --check --diff qubes > /tmp/black.log 2>&1; e=$?
        tail -n 3 /tmp/black.log; echo "black (whole qubes/, as CI) exit=$e"
        python3 -m pylint qubes/vm/adminvm.py qubes/tests/vm/adminvm.py > /tmp/pylint.log 2>&1; e=$?
        grep -E "^qubes/|rated" /tmp/pylint.log | tail -n 12; echo "pylint exit=$e"
        mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > /tmp/mypy.log 2>&1; e=$?
        tail -n 5 /tmp/mypy.log; echo "mypy exit=$e"' > "$LOG/lint-$arm.log" 2>&1
    echo "== lint $arm"; cat "$LOG/lint-$arm.log"
done
wait
echo "== suite failure sets"
for a in prhead rev; do echo "$a: $(wc -l < $LOG/suite-$a.fails) failing ids; last line: $(tail -n 1 $LOG/suite-$a.raw)"; done
echo "only on PR head:"; comm -23 "$LOG/suite-prhead.fails" "$LOG/suite-rev.fails"
echo "only on revision:"; comm -13 "$LOG/suite-prhead.fails" "$LOG/suite-rev.fails"
echo "revision vs stored main run (PERF-855-BEN, same image, main $MAIN):"
comm -3 <earlier work dir>/logs/unit-qubes/suite-main.fails "$LOG/suite-rev.fails" | head -20
echo "UNIT_REV_DONE"
