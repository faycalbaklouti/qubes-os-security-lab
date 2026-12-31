#!/bin/bash
# Check every patch before and after the fix.
#
# Usage: [VERIFY_TMP=/scratch/dir] REPOS_SEARCH_PATH=/dir1:/dir2 ./verify.sh
#
# REPOS_SEARCH_PATH (default ./repos) is a colon separated list of
# directories. Together they hold git checkouts of qubes-core-admin,
# qubes-core-agent-linux, qubes-core-admin-linux and qubes-core-qrexec. The
# "before" tree is the base commit from trees.json plus the test patches, the
# "after" tree adds the fixes. Checks that must fail before the fix have to
# exit with 1, checks after it with 0.
set -u

here=$(cd "$(dirname "$0")" && pwd)
search_path=${REPOS_SEARCH_PATH:-./repos}
work=$(mktemp -d ${VERIFY_TMP:+-p "$VERIFY_TMP"}) || exit 2
trap 'rm -rf "$work"' EXIT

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
repos="qubes-core-admin qubes-core-agent-linux qubes-core-admin-linux"

trees_field() { # field repository
    python3 -c 'import json, sys
for tree in json.load(open(sys.argv[1])):
    if tree["repo"].endswith("/" + sys.argv[3]):
        print(tree[sys.argv[2]])' "$here/trees.json" "$1" "$2"
}

prepare() { # arm
    local arm=$1 repo base patch
    for repo in $repos; do
        base=$(trees_field base_commit "$repo")
        mkdir -p "$work/$arm/$repo"
        git -C "$(repo_dir "$repo" "$base")" archive "$base" |
            tar -x -C "$work/$arm/$repo"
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
}

# expect ARM EXPECTED-RC DESCRIPTION FILTER COMMAND...
# The filter is an egrep pattern for the output lines worth showing.
expect() {
    local arm=$1 want=$2 what=$3 filter=$4 rc
    shift 4
    (cd "$work/$arm" && "$@") >"$work/out.txt" 2>&1
    rc=$?
    echo "== $arm: $what (exit $rc, expected $want)"
    tr -d '\000' <"$work/out.txt" |
        sed -e "s#$work/$arm#TREE#g" -e "s#$work#TMP#g" |
        grep -E "$filter" | head -12
    if [ "$rc" -ne "$want" ]; then
        echo "UNEXPECTED exit code $rc for: $what"
        status=1
    fi
}

summary='^(OK|FAIL|ERROR|FAILED|[0-9]+ (passed|failed)|=+ .*(passed|failed))'

pytest_in() { # repo args...
    local repo=$1
    shift
    cd "$repo" &&
        PYTHONPATH="$work/$arm/qubes-core-admin/test-packages:$work/$arm/qubes-core-qrexec:$work/$arm/$repo" \
        python3 -m pytest -q -p no:cacheprovider "$@"
}

# The patches rebuild the exact trees that trees.json lists.
for repo in $repos; do
    base=$(trees_field base_commit "$repo")
    git clone -q --no-checkout "$(repo_dir "$repo" "$base")" "$work/am/$repo" &&
    (
        cd "$work/am/$repo" &&
        git checkout -q "$base" &&
        git -c user.name=am -c user.email=am@example.org am -q \
            "$here/patches/$repo/"*.patch
    ) >"$work/am.txt" 2>&1 || { cat "$work/am.txt"; status=1; }
    got=$(git -C "$work/am/$repo" rev-parse 'HEAD^{tree}')
    want=$(trees_field head_tree "$repo")
    echo "== git am: $repo tree $got, expected $want"
    [ "$got" = "$want" ] || { echo "UNEXPECTED tree for $repo"; status=1; }
done

prepare before
prepare after

for arm in before after; do
    if [ "$arm" = before ]; then want=1; else want=0; fi
    expect $arm $want "core-admin: preferred memory of a low maxmem qube" \
        "$summary" pytest_in qubes-core-admin \
        qubes/tests/qmemman.py::TC_00_Qmemman_algo::test_012_pref_mem_domU_low_maxmem
    for harness in vif_nat_peer_mac early_vm_config_hosts dnat_without_dbus \
            pciback_fail_open efi_default_removed; do
        expect $arm $want "$harness.py" '.' \
            python3 "$here/harnesses/$harness.py" "$work/$arm"
    done
done

# Existing tests of the touched module and the syntax of the touched scripts
# still pass after the fixes.
arm=after
expect after 0 "core-admin: qmemman tests" "$summary" \
    pytest_in qubes-core-admin qubes/tests/qmemman.py
for script in network/vif-route-qubes network/vif-qubes-nat.sh \
        vm-systemd/qubes-early-vm-config.sh; do
    expect after 0 "bash -n $script" '.' \
        bash -n "$work/after/qubes-core-agent-linux/$script"
done
expect after 0 "bash -n qubes-pciback.sh" '.' \
    bash -n "$work/after/qubes-core-admin-linux/dracut/modules.d/90qubes-pciback/qubes-pciback.sh"
expect after 0 "sh -n kernel-xen-efi.install" '.' \
    sh -n "$work/after/qubes-core-admin-linux/system-config/kernel-xen-efi.install"
expect after 0 "parse qubes-setup-dnat-to-ns" '.' \
    python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' \
    "$work/after/qubes-core-agent-linux/network/qubes-setup-dnat-to-ns"

if [ "$status" -eq 0 ]; then
    echo "ALL CHECKS AS EXPECTED"
fi
exit "$status"
