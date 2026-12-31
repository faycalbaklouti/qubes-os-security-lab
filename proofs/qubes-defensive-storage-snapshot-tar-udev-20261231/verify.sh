#!/bin/bash
# Check every patch before and after the fix.
#
# Usage: [VERIFY_TMP=/scratch] REPOS_SEARCH_PATH=/dir1:/dir2 ./verify.sh
#
# REPOS_SEARCH_PATH (default ./repos) is a colon-separated list of
# directories. The first one that holds a git checkout of a repository is
# used for it: qubes-core-admin, qubes-core-admin-client,
# qubes-core-agent-linux, qubes-linux-utils and qubes-core-qrexec.
# The "before" tree is the base commit from trees.json plus the test patches,
# the "after" tree adds the fixes. Both are made with git am in a temporary
# clone. The tree of the last commit of the "after" arm must equal head_tree
# in trees.json. Tests that must fail before the fix have to exit with 1,
# tests after it with 0. VERIFY_TMP (default /tmp) is the directory for the
# temporary clones, which are removed at the end.
set -u

here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "${VERIFY_TMP:-/tmp}"
work=$(mktemp -d "${VERIFY_TMP:-/tmp}/verify.XXXXXX")
trap 'rm -rf "$work"' EXIT
export PYTHONDONTWRITEBYTECODE=1
status=0

field_of() { # repo field
    python3 -c 'import json, sys
for tree in json.load(open(sys.argv[1])):
    if tree["repo"].endswith("/" + sys.argv[2]):
        print(tree[sys.argv[3]])' "$here/trees.json" "$1" "$2"
}

find_repo() { # repo
    local dir IFS=:
    for dir in ${REPOS_SEARCH_PATH:-./repos}; do
        if [ -e "$dir/$1/.git" ]; then
            (cd "$dir/$1" && pwd)
            return 0
        fi
    done
    echo "no checkout of $1 in ${REPOS_SEARCH_PATH:-./repos}" >&2
    return 1
}

prepare() { # arm
    local arm=$1 repo patch src tree want
    for repo in qubes-core-admin qubes-core-admin-client \
            qubes-core-agent-linux qubes-linux-utils; do
        src=$(find_repo "$repo") || exit 2
        git clone -q --no-checkout "$src" "$work/$arm/$repo" &&
            git -C "$work/$arm/$repo" checkout -q "$(field_of "$repo" base_commit)" ||
            { echo "cannot check out the base of $repo"; exit 2; }
        for patch in "$here/patches/$repo/"*.patch; do
            case $patch in
                *-tests-*) ;;
                *) [ "$arm" = after ] || continue;;
            esac
            git -C "$work/$arm/$repo" -c user.name=verify \
                -c user.email=verify@example.invalid am -q "$patch" ||
                { echo "cannot apply $(basename "$patch") to $arm"; exit 2; }
        done
        if [ "$arm" = after ]; then
            tree=$(git -C "$work/$arm/$repo" rev-parse 'HEAD^{tree}')
            want=$(field_of "$repo" head_tree)
            echo "== after: tree of $repo is $tree (expected $want)"
            [ "$tree" = "$want" ] || { echo "UNEXPECTED tree for $repo"; status=1; }
        fi
    done
    src=$(find_repo qubes-core-qrexec) || exit 2
    mkdir -p "$work/$arm/qubes-core-qrexec"
    git -C "$src" archive HEAD | tar -x -C "$work/$arm/qubes-core-qrexec"
}

expect() { # arm expected-rc description command...
    local arm=$1 want=$2 what=$3 rc
    shift 3
    (cd "$work/$arm" && "$@") >"$work/out.txt" 2>&1
    rc=$?
    echo "== $arm: $what (exit $rc, expected $want)"
    tr -d '\000' <"$work/out.txt" |
        sed -e "s#$work/$arm#TREE#g" -e "s#$work#TMP#g" |
        grep -E '^(FAIL|ERROR|OK|FAILED|[0-9]+ (passed|failed)|=+ .*(passed|failed))' |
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
        PYTHONPATH="$work/$arm/qubes-core-qrexec:${PYTHONPATH:-}" \
        python3 -m pytest -q -p no:cacheprovider "$@"
}

prepare before
prepare after

for arm in before after; do
    if [ "$arm" = before ]; then want=1; else want=0; fi
    expect $arm $want "core-admin: failed clone removes volumes" \
        pytest_in qubes-core-admin \
        "qubes/tests/storage.py::TC_10_Storage::test_010_clone_failure_removes_volumes"
    expect $arm $want "core-admin: tarwriter pads odd sizes" \
        pytest_in qubes-core-admin \
        "qubes/tests/tarwriter.py::TC_00_TarWriter::test_008_size_not_multiple_of_block"
    expect $arm $want "core-admin-client: owner name with a space" \
        pytest_in qubes-core-admin-client \
        "qubesadmin/tests/backup/restore.py::TC_00_BackupRestore::test_032_extract_owner_name_with_space"
    for harness in destroy_snapshot:qubes-core-admin \
            import_trap:qubes-core-admin \
            resize_rootfs:qubes-core-agent-linux \
            udev_block_remove:qubes-linux-utils; do
        expect $arm $want "${harness%%:*}.py" \
            python3 "$here/harnesses/${harness%%:*}.py" "$work/$arm"
    done
done

# Existing tests of the touched modules still pass after the fixes.
arm=after
expect after 0 "core-admin: tarwriter and storage tests" \
    pytest_in qubes-core-admin qubes/tests/tarwriter.py \
    "qubes/tests/storage.py::TC_10_Storage"
expect after 0 "core-admin-client: backup restore tests" \
    pytest_in qubes-core-admin-client qubesadmin/tests/backup/restore.py
for script in qubes-core-admin/linux/system-config/destroy-snapshot \
        qubes-core-admin/qubes-rpc/admin.vm.volume.Import \
        qubes-core-agent-linux/qubes-rpc/resize-rootfs \
        qubes-linux-utils/udev/udev-block-remove \
        qubes-linux-utils/udev/udev-block-add-change; do
    case $script in
        *resize-rootfs|*udev-block-remove) shell=sh;;
        *) shell=bash;;
    esac
    expect after 0 "$shell -n ${script##*/}" "$shell" -n "$work/after/$script"
done

if [ "$status" -eq 0 ]; then
    echo "ALL CHECKS AS EXPECTED"
fi
exit "$status"
