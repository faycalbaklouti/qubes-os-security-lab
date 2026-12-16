#!/bin/bash
# Unit tests of qubes-core-admin in the CI container (localhost/qubes-ci-ca) for the branch on
# ben-grande:cache-devices-xml: the whole suite minus integ on ben's head and on ours, the device
# modules at every commit of ours, the three arms of the new tests, and lint on both heads.
# usage: unit-ben.sh <head-commit>
set -u
S=/srv/lanes/PERF-855-BEN
REPO=$S/tmp/qubes-core-admin
LOG=$S/logs/unit-ben
BEN=e9da89d7724c56df0c73d584d80e13abddd797c5
BASE=747cff1df24e48181926adaa1a3d578c73c17fd4
HEAD_C=$1
mkdir -p "$LOG"

run() {  # run <worktree> <pytest args...>
    local src=$1; shift
    podman run --rm --network=none -v "$src":/src:z -w /src localhost/qubes-ci-ca bash -c \
        'mkdir -p /tmp/egg && python3 setup.py -q egg_info --egg-base /tmp/egg >/dev/null 2>&1; export PYTHONPATH=/tmp/egg:/src/test-packages:/opt/qubes-core-qrexec:$PYTHONPATH; timeout 3000 python3 -m pytest -q -p no:cacheprovider -rfE '"$*"' 2>&1'
}

wt() {  # wt <name> <commit>: a detached worktree at <commit>
    local d=$S/tmp/ut-$1
    [ -d "$d" ] || git -C "$REPO" worktree add -q --detach "$d" "$2"
    git -C "$d" checkout -q -f --detach "$2"
    echo "$d"
}

# 1. the whole unit suite, ben's head and ours, in parallel, run the way this base's run-tests
#    runs it (qubes.tests.run: no pytest configuration yet; integration tests load only in dom0)
for arm in ben ours; do
    c=$BEN; [ $arm = ours ] && c=$HEAD_C
    d=$(wt full-$arm $c)
    (podman run --rm --network=none -v "$d":/src:z -w /src localhost/qubes-ci-ca bash -c \
        'mkdir -p /tmp/egg && python3 setup.py -q egg_info --egg-base /tmp/egg >/dev/null 2>&1; export PYTHONPATH=/tmp/egg:/src/test-packages:/opt/qubes-core-qrexec QUBES_TEST=1; timeout 3000 python3 -m qubes.tests.run 2>&1' \
        | sed 's/\x1b\[[0-9;]*m//g' > "$LOG/suite-full-$arm.raw"
     grep -E '^(FAIL|ERROR): |^Ran |^OK|^FAILED' "$LOG/suite-full-$arm.raw" > "$LOG/suite-full-$arm.log"
     echo "SUITE_DONE $arm $(tail -2 $LOG/suite-full-$arm.log | tr '\n' ' ')") &
done
wait

# 2. device modules at every commit from ben's head to ours
d=$(wt percommit $BEN)
for c in $(git -C "$REPO" rev-list --reverse $BEN^..$HEAD_C); do
    git -C "$d" checkout -q -f --detach $c
    echo "== $(git -C "$d" log -1 --format='%h %s') : $(run "$d" qubes/tests/devices_block.py qubes/tests/devices_pci.py | tail -1)"
done > "$LOG/devices-per-commit.log"
cat "$LOG/devices-per-commit.log"

# 3. the new tests (always the files of our head) against the code of each arm:
#    ben's base, ben's head, ours before the block fix, ours, ours with both fixes reverted
FIX=$(git -C "$REPO" log --format=%H --grep='^ext/block: look attachments up once per device listing' $BEN..$HEAD_C)
PCIFIX=$(git -C "$REPO" log --format=%H --grep='^ext/pci: drop the lifetime device caches' $BEN..$HEAD_C)
T14=qubes/tests/devices_block.py::TC_00_Block::test_014_devices_list_attachments
T004=qubes/tests/devices_pci.py::TC_10_PCI::test_004_list_reads_node_xml_once_per_listing
d=$(wt arms $HEAD_C)
{
    for arm in base ben before-fix head reverted; do
        case $arm in
            base) git -C "$d" checkout -q -f --detach $BASE ;;
            ben) git -C "$d" checkout -q -f --detach $BEN ;;
            before-fix) git -C "$d" checkout -q -f --detach $FIX^ ;;
            head) git -C "$d" checkout -q -f --detach $HEAD_C ;;
            reverted) git -C "$d" checkout -q -f --detach $HEAD_C
                      git -C "$d" revert --no-commit $FIX $PCIFIX > /dev/null ;;
        esac
        git -C "$d" checkout $HEAD_C -- qubes/tests/devices_block.py qubes/tests/devices_pci.py
        echo "== arm $arm: code at $(git -C "$d" log -1 --format='%h %s')$( [ $arm = reverted ] && echo ' with both fixes reverted')"
        run "$d" "$T14" "$T004" | grep -E '^(FAILED|ERROR) |passed|failed' | head -12
        git -C "$d" revert --quit 2> /dev/null
    done
    git -C "$d" checkout -q -f --detach $HEAD_C
} > "$LOG/three-arms.log" 2>&1
cat "$LOG/three-arms.log"

# 4. lint as CI runs it, on ben's head and on ours: black on the touched files, pylint, mypy
for arm in ben ours; do
    c=$BEN; [ $arm = ours ] && c=$HEAD_C
    d=$(wt full-$arm $c)
    podman run --rm --network=none -v "$d":/src:z -w /src localhost/qubes-ci-ca bash -c '
        export PYTHONPATH=/src/test-packages:/opt/qubes-core-qrexec
        black -l80 --check qubes/ext/block.py qubes/ext/pci.py qubes/tests/devices_block.py qubes/tests/devices_pci.py qubes/tests/integ/devices_block.py > /tmp/black.log 2>&1; e=$?
        tail -3 /tmp/black.log; echo "black exit=$e"
        python3 -m pylint qubes/ext/block.py qubes/ext/pci.py > /tmp/pylint.log 2>&1; e=$?
        grep -E "^qubes/|rated" /tmp/pylint.log | tail -8; echo "pylint exit=$e"
        mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > /tmp/mypy.log 2>&1; e=$?
        tail -4 /tmp/mypy.log; echo "mypy exit=$e"' > "$LOG/lint-$arm.log" 2>&1
    echo "== lint $arm"; cat "$LOG/lint-$arm.log"
done
echo "UNIT_BEN_DONE"
