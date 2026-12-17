#!/bin/bash
# PERF-855-BEN, QubesOS PR branch: unit tests in the CI container (localhost/qubes-ci-ca).
# 1. device and adminvm test modules at every commit from main to the head
# 2. the whole unit suite (integration tests excluded) on main and on the head
# 3. the new tests (files of the head) against the code of each arm
# 4. lint as CI runs it, on main and on the head
# usage: unit-qubes.sh <head-commit>
set -u
S=/srv/lanes/PERF-855-BEN
REPO=$S/tmp/qubes-core-admin
LOG=$S/logs/unit-qubes
MAIN=$(git -C "$REPO" rev-parse origin/main)
HEAD_C=$(git -C "$REPO" rev-parse "$1")
mkdir -p "$LOG"
echo "main=$MAIN head=$HEAD_C host=$(hostname) date=$(date -u +%FT%TZ)" > "$LOG/info.txt"
podman run --rm localhost/qubes-ci-ca bash -c 'cat /etc/fedora-release; python3 --version; python3 -m pytest --version; black --version | head -1; python3 -m pylint --version | head -1; mypy --version' >> "$LOG/info.txt" 2>&1

run() {  # run <worktree> <pytest args...>
    local src=$1; shift
    podman run --rm --network=none -v "$src":/src:z -w /src localhost/qubes-ci-ca bash -c \
        'mkdir -p /tmp/egg && python3 setup.py -q egg_info --egg-base /tmp/egg >/dev/null 2>&1; export PYTHONPATH=/tmp/egg:/src/test-packages:/opt/qubes-core-qrexec:$PYTHONPATH; timeout 3000 python3 -m pytest -q -p no:cacheprovider -rfE '"$*"' 2>&1'
}
wt() {  # wt <name> <commit>
    local d=$S/tmp/uq-$1
    [ -d "$d" ] || git -C "$REPO" worktree add -q --detach "$d" "$2"
    git -C "$d" checkout -q -f --detach "$2"
    echo "$d"
}
MODS="qubes/tests/devices_block.py qubes/tests/devices_pci.py qubes/tests/vm/adminvm.py"

# 2 (started first, runs in the background)
for arm in main head; do
    c=$MAIN; [ $arm = head ] && c=$HEAD_C
    d=$(wt full-$arm $c)
    (run "$d" qubes/tests --ignore=qubes/tests/integ | sed 's/\x1b\[[0-9;]*m//g' > "$LOG/suite-$arm.raw"
     grep -E '^(FAILED|ERROR) ' "$LOG/suite-$arm.raw" | sed 's/ - .*//' | sort > "$LOG/suite-$arm.fails"
     echo "SUITE_DONE $arm $(tail -1 $LOG/suite-$arm.raw)") &
done

# 1
d=$(wt percommit $MAIN)
for c in $MAIN $(git -C "$REPO" rev-list --reverse $MAIN..$HEAD_C); do
    git -C "$d" checkout -q -f --detach $c
    echo "== $(git -C "$d" log -1 --format='%h %an: %s') : $(run "$d" $MODS | tail -1)"
    run "$d" $MODS | grep -E '^(FAILED|ERROR|SUBFAILED)' | sed 's/ - .*//' | head -12 | sed 's/^/     /'
done > "$LOG/modules-per-commit.log"
cat "$LOG/modules-per-commit.log"

# 3
pick() { git -C "$REPO" log --format=%H --grep="^$1" $MAIN..$HEAD_C; }
BEN2=$(pick 'Cache PCI devices')
VIRT=$(pick 'vm/adminvm: add the virt_mode property')
PCIFIX=$(pick 'ext/pci: keep the PCI device caches in step with qubes')
BLOCKFIX=$(pick 'ext/block: look attachments up once per device listing')
NEW="qubes/tests/devices_pci.py::TC_10_PCI::test_000_unsupported_device qubes/tests/devices_pci.py::TC_10_PCI::test_005_list_attached_after_attach_detach qubes/tests/devices_pci.py::TC_10_PCI::test_006_list_attached_after_shutdown qubes/tests/devices_pci.py::TC_10_PCI::test_007_list_attached_failure_not_cached qubes/tests/devices_pci.py::TC_10_PCI::test_001_list_attached qubes/tests/devices_block.py::TC_00_Block::test_014_devices_list_attachments qubes/tests/devices_block.py::TC_00_Block::test_011_devices_list_empty qubes/tests/devices_block.py::TC_00_Block::test_000_device_get"
d=$(wt arms $HEAD_C)
{
    for arm in main ben before-block-fix head reverted; do
        case $arm in
            main) git -C "$d" checkout -q -f --detach $MAIN ;;
            ben) git -C "$d" checkout -q -f --detach $BEN2 ;;
            before-block-fix) git -C "$d" checkout -q -f --detach $BLOCKFIX^ ;;
            head) git -C "$d" checkout -q -f --detach $HEAD_C ;;
            reverted) git -C "$d" checkout -q -f --detach $HEAD_C
                      git -C "$d" revert --no-commit $BLOCKFIX $PCIFIX $VIRT > /dev/null ;;
        esac
        git -C "$d" checkout $HEAD_C -- qubes/tests/devices_block.py qubes/tests/devices_pci.py
        echo "== arm $arm: code at $(git -C "$d" log -1 --format='%h %s')$( [ $arm = reverted ] && echo ' with our three fixes reverted')"
        run "$d" $NEW | grep -E '^(FAILED|ERROR|SUBFAILED) |passed|failed' | sed 's/ - .*//' | head -14
        git -C "$d" revert --quit 2> /dev/null
    done
    git -C "$d" checkout -q -f --detach $HEAD_C
} > "$LOG/three-arms.log" 2>&1
cat "$LOG/three-arms.log"

# 4
for arm in main head; do
    c=$MAIN; [ $arm = head ] && c=$HEAD_C
    d=$(wt lint-$arm $c)
    podman run --rm --network=none -v "$d":/src:z -w /src localhost/qubes-ci-ca bash -c '
        export PYTHONPATH=/src/test-packages:/opt/qubes-core-qrexec
        black -l80 --check --diff qubes > /tmp/black.log 2>&1; e=$?
        tail -3 /tmp/black.log; echo "black (whole qubes/, as CI) exit=$e"
        python3 -m pylint qubes/ext/block.py qubes/ext/pci.py qubes/vm/adminvm.py > /tmp/pylint.log 2>&1; e=$?
        grep -E "^qubes/|rated" /tmp/pylint.log | tail -12; echo "pylint exit=$e"
        mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > /tmp/mypy.log 2>&1; e=$?
        tail -5 /tmp/mypy.log; echo "mypy exit=$e"' > "$LOG/lint-$arm.log" 2>&1
    echo "== lint $arm"; cat "$LOG/lint-$arm.log"
done
wait
echo "== suite failure sets: only on main / only on head"
comm -23 "$LOG/suite-main.fails" "$LOG/suite-head.fails" | sed 's/^/main-only: /'
comm -13 "$LOG/suite-main.fails" "$LOG/suite-head.fails" | sed 's/^/head-only: /'
echo "UNIT_QUBES_DONE"
