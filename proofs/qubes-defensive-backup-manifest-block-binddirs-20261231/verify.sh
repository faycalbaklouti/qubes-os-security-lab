#!/bin/bash
# Check every patch before and after the fix.
#
# Usage: [VERIFY_TMP=/scratch/dir] REPOS_SEARCH_PATH=/dir1:/dir2 ./verify.sh
#
# REPOS_SEARCH_PATH (default ./repos) is a colon separated list of
# directories. Together they hold git checkouts of qubes-core-admin,
# qubes-core-admin-client, qubes-core-agent-linux and qubes-core-qrexec. The
# "before" tree is the base commit from trees.json plus the test patches, the
# "after" tree adds the fixes. Tests that must fail before the fix have to
# exit with 1, tests after it with 0.
set -u

here=$(cd "$(dirname "$0")" && pwd)
search_path=${REPOS_SEARCH_PATH:-./repos}
created_tmp=
if [ -n "${VERIFY_TMP:-}" ] && [ ! -d "$VERIFY_TMP" ]; then
    created_tmp=$VERIFY_TMP
fi
if [ -n "${VERIFY_TMP:-}" ]; then
    mkdir -p "$VERIFY_TMP" || exit 1
fi
work=$(mktemp -d ${VERIFY_TMP:+-p "$VERIFY_TMP"}) || exit 1
trap 'rm -rf "$work"; [ -z "$created_tmp" ] || rm -rf "$created_tmp"' EXIT

repo_dir() { # repository name, commit
    local dir
    local IFS=:
    for dir in $search_path; do
        if git -C "$dir/$1" cat-file -e "$2^{commit}" 2>/dev/null; then
            (cd "$dir/$1" && pwd)
            return
        fi
    done
    echo "commit $2 of $1 not found in $search_path" >&2
    exit 2
}

export PYTHONDONTWRITEBYTECODE=1 HOME="$work/home" TMPDIR="$work/tmp" QUBES_TEST=1
mkdir -p "$HOME" "$TMPDIR"
status=0

base_of() {
    python3 -c 'import json, sys
for tree in json.load(open(sys.argv[1])):
    if tree["repo"].endswith("/" + sys.argv[2]):
        print(tree["base_commit"])' "$here/trees.json" "$1"
}

tree_of() {
    python3 -c 'import json, sys
for tree in json.load(open(sys.argv[1])):
    if tree["repo"].endswith("/" + sys.argv[2]):
        print(tree["head_tree"])' "$here/trees.json" "$1"
}

prepare() { # arm
    local arm=$1 repo patch
    for repo in qubes-core-admin qubes-core-admin-client \
            qubes-core-agent-linux; do
        mkdir -p "$work/$arm/$repo"
        git -C "$(repo_dir "$repo" "$(base_of "$repo")")" \
            archive "$(base_of "$repo")" | tar -x -C "$work/$arm/$repo"
        for patch in "$here/patches/$repo/"*.patch; do
            case $(basename "$patch") in
                *-tests-*) ;;
                *) [ "$arm" = after ] || continue;;
            esac
            (cd "$work/$arm/$repo" && git apply --whitespace=nowarn "$patch") ||
                { echo "cannot apply $(basename "$patch") to $arm"; exit 2; }
        done
    done
    mkdir -p "$work/$arm/qubes-core-qrexec"
    git -C "$(repo_dir qubes-core-qrexec HEAD)" archive HEAD |
        tar -x -C "$work/$arm/qubes-core-qrexec"
    (cd "$work/$arm/qubes-core-admin" &&
        python3 setup.py egg_info --egg-base test-packages >/dev/null 2>&1)
}

expect() { # arm expected-rc description command...
    local arm=$1 want=$2 what=$3 rc
    shift 3
    (cd "$work/$arm" && "$@") >"$work/out.txt" 2>&1
    rc=$?
    echo "== $arm: $what (exit $rc, expected $want)"
    tr -d '\000' <"$work/out.txt" |
        sed -e "s#$work/$arm#TREE#g" -e "s#$work#TMP#g" |
        grep -E '^(OK|FAIL|ERROR|FAILED|[0-9]+ (passed|failed)|=+ .*(passed|failed))' |
        head -8
    if [ "$rc" -ne "$want" ]; then
        echo "UNEXPECTED exit code $rc for: $what"
        status=1
    fi
}

pytest_in() { # repo args...
    local repo=$1
    shift
    cd "$repo" &&
        PYTHONPATH="$work/$arm/qubes-core-admin/test-packages:$work/$arm/qubes-core-qrexec:$work/$arm/$repo/test-packages:$work/$arm/$repo:${PYTHONPATH:-}" \
        python3 -m pytest -q -p no:cacheprovider "$@"
}

# The patches rebuild the exact trees that trees.json lists.
for repo in qubes-core-admin qubes-core-admin-client qubes-core-agent-linux; do
    mkdir -p "$work/am/$repo"
    git -C "$(repo_dir "$repo" "$(base_of "$repo")")" \
        archive "$(base_of "$repo")" | tar -x -C "$work/am/$repo"
    (
        cd "$work/am/$repo" &&
        git init -q &&
        git add -A &&
        git -c user.name=base -c user.email=base@example.org commit -q -m base &&
        git -c user.name=am -c user.email=am@example.org am -q \
            "$here/patches/$repo/"*.patch
    ) >"$work/am.txt" 2>&1 || { cat "$work/am.txt"; status=1; }
    got=$(git -C "$work/am/$repo" rev-parse 'HEAD^{tree}')
    want=$(tree_of "$repo")
    echo "== git am: $repo tree $got, expected $want"
    [ "$got" = "$want" ] || { echo "UNEXPECTED tree for $repo"; status=1; }
done

prepare before
prepare after

block=qubes/tests/devices_block.py::TC_00_Block
assign=qubes/tests/devices.py::TC_03_DeviceAssignment
restore=qubesadmin/tests/backup/restore.py::TC_00_BackupRestore
for arm in before after; do
    if [ "$arm" = before ]; then want=1; else want=0; fi
    expect $arm $want "core-admin: partition of an attached disk" \
        pytest_in qubes-core-admin "$block::test_052_attach_partition_of_attached_disk"
    expect $arm $want "core-admin: disk with an attached partition" \
        pytest_in qubes-core-admin "$block::test_053_attach_disk_with_attached_partition"
    expect $arm $want "core-admin: unknown parent identity" \
        pytest_in qubes-core-admin "$assign::test_043_unidentified_device_not_matched"
    expect $arm $want "core-admin: files listed in qubes.xml" \
        pytest_in qubes-core-admin \
        "qubes/tests/backup.py::TC_20_BackupTarget::test_030_qubes_xml_lists_files_of_qube"
    expect $arm $want "core-admin-client: missing required file" \
        pytest_in qubes-core-admin-client "$restore::test_033_extract_required_file_missing"
    expect $arm $want "core-admin-client: failed volume import" \
        pytest_in qubes-core-admin-client "$restore::test_035_volume_import_error_raised"
    expect $arm $want "core-admin-client: required files from qubes.xml" \
        pytest_in qubes-core-admin-client "$restore::test_036_restore_do_requires_listed_files"
    expect $arm $want "core-admin-client: failed firewall import" \
        pytest_in qubes-core-admin-client "$restore::test_037_firewall_import_error_raised"
    expect $arm $want "core-admin-client: parse the file list" \
        pytest_in qubes-core-admin-client \
        "qubesadmin/tests/backup/backupcompatibility.py::TC_00_QubesXML::test_011_qubes_xml_r4_backup_files"
    for harness in block_overlap:qubes-core-admin \
            block_device_id:qubes-core-admin \
            backup_restore_integrity:qubes-core-admin-client \
            bind_dirs_symlink:qubes-core-agent-linux; do
        expect $arm $want "${harness%%:*}.py" \
            python3 "$here/harnesses/${harness%%:*}.py" "$work/$arm"
    done
done

# Existing tests of the touched modules still pass after the fixes.
arm=after
expect after 0 "core-admin: block, device and backup tests" \
    pytest_in qubes-core-admin qubes/tests/devices_block.py \
    qubes/tests/devices.py qubes/tests/backup.py
expect after 0 "core-admin-client: backup tests" \
    pytest_in qubes-core-admin-client qubesadmin/tests/backup/restore.py \
    qubesadmin/tests/backup/backupcompatibility.py \
    qubesadmin/tests/backup/dispvm.py
expect after 0 "bash -n bind-dirs.sh" \
    bash -n "$work/after/qubes-core-agent-linux/vm-systemd/bind-dirs.sh"

if [ "$status" -eq 0 ]; then
    echo "ALL CHECKS AS EXPECTED"
fi
exit "$status"
