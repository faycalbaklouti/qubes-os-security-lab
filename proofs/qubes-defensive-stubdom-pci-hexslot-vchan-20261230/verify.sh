#!/bin/bash
# Runs every check of this bundle before and after the patches. The exit status
# is 0 only when each "before" run fails and each "after" run passes.
#
# "before" is the base commit of trees.json. For qubes-core-admin it also has
# the test patches (kind test), which the fix patches make pass. The two C
# repositories have no test suite, so their checks are the programs in
# harnesses/, run against the tree. "after" is the base with every patch of
# patches/<repository>/, applied with git am. The tree of the result is
# compared with trees.json.
#
# The checkouts are only read: each run uses a shared clone in a scratch
# directory that is removed at the end.
#
# REPOS_SEARCH_PATH  directories that hold checkouts of the repositories of
#                    trees.json and of qubes-core-qrexec, separated by colons.
#                    A repository is taken from the first directory that has
#                    it (default: the directory repos in the current directory).
# VERIFY_TMP         directory for the scratch files, must allow running
#                    programs, is created when missing and removed again when
#                    it was created here (default: TMPDIR, else /tmp)
#
# Needs: git, gcc with AddressSanitizer and UBSan, the Xen development headers
# (xenctrl.h, xenstore.h, libxenvchan.h), and python3 with pytest, lxml, jinja2
# and the libvirt bindings.
exec < /dev/null
DIR="$(cd "$(dirname "$0")" && pwd)"
IFS=: read -r -a SEARCH <<< "${REPOS_SEARCH_PATH:-./repos}"
for i in "${!SEARCH[@]}"; do
    SEARCH[i]="$(cd "${SEARCH[i]}" 2>/dev/null && pwd || echo "${SEARCH[i]}")"
done
cd "$DIR" || exit 1
WORK=""
CREATED_TMP=""
cleanup() {
    [ -z "$WORK" ] || rm -rf "$WORK"
    [ -z "$CREATED_TMP" ] || rmdir "$CREATED_TMP" 2>/dev/null
}
trap cleanup EXIT
if [ -n "$VERIFY_TMP" ]; then
    [ -d "$VERIFY_TMP" ] || CREATED_TMP="$VERIFY_TMP"
    mkdir -p "$VERIFY_TMP" || exit 1
fi
WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/verifyXXXXXXXXXX")" || exit 1
export TMPDIR="$WORK/tmp"
mkdir "$TMPDIR" || exit 1
chmod 755 "$WORK" "$TMPDIR"
export PYTHONDONTWRITEBYTECODE=1 NO_COLOR=1
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
MISMATCHES=0

json() { python3 -c "import json,sys; d=json.load(open('$DIR/trees.json')); $1"; }
base_of() { json "print(d['$1']['base_commit'])"; }
head_tree_of() { json "print(d['$1']['head_tree'])"; }
patches_of() { json "
for c in d['$1']['commits']:
    if '$2' == 'all' or c['kind'] == '$2':
        print('$DIR/' + c['patch'])"; }
section() { printf '\n######## %s\n' "$*"; }

# repo_path REPO: the first checkout of REPO in the search path
repo_path() {
    local root
    for root in "${SEARCH[@]}"; do
        [ -e "$root/$1/.git" ] || continue
        echo "$root/$1"
        return 0
    done
    echo "no checkout of $1 in ${SEARCH[*]}" >&2
    return 1
}

# checkout REPO NAME KIND: shared clone at the base commit with the patches of
# KIND on top (none, test or all)
checkout() {
    local repo="$1" name="$2" p src
    src="$(repo_path "$repo")" || exit 1
    git clone -q --shared --no-checkout "$src" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" || exit 1
    [ "$3" = none ] && return 0
    for p in $(patches_of "$repo" "$3"); do
        git -C "$WORK/$name" "${GIT_ID[@]}" am -q --whitespace=nowarn "$p" || { echo "cannot apply $p"; exit 1; }
    done
}

tree_check() {
    local got want
    got="$(git -C "$WORK/$2" rev-parse 'HEAD^{tree}')"
    want="$(head_tree_of "$1")"
    if [ "$got" = "$want" ]; then echo "$1: tree $got matches trees.json"; else
        echo "$1: tree $got, trees.json has $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}

# expect fail|pass LABEL COMMAND...
# fail means exit status 1, a failed assertion; 2 to 4 are collection or import errors
expect() {
    local want="$1" label="$2" rc
    shift 2
    "$@"
    rc=$?
    if { [ "$want" = pass ] && [ "$rc" -eq 0 ]; } || { [ "$want" = fail ] && [ "$rc" -eq 1 ]; }; then
        echo ">>> $label: exit status $rc, as expected ($want)"
    else
        echo ">>> $label: exit status $rc, expected $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}

# show: keeps the result lines of a run and hides the scratch directory
show() {
    sed -e "s|$DIR/||g" -e "s|$WORK|<scratch>|g" \
        | grep -E '(ImportError|ModuleNotFoundError|^ok: |^FAIL: |^FAILED|^VERDICT|^Ran |^OK|passed|failed)' \
        | cut -c1-200 | sed 's/^/    /'
}

# unit TREE: the tests of the qubes-core-admin patches in TREE
unit() {
    local out rc t="$WORK/$1"
    mkdir -p "$WORK/egg-$1"
    (cd "$t" && python3 setup.py -q egg_info --egg-base "$WORK/egg-$1" > /dev/null 2>&1)
    out="$(cd "$t" && PYTHONPATH="$WORK/core-qrexec-ctx:$WORK/egg-$1:test-packages:." python3 -m pytest -p no:cacheprovider -q \
        qubes/tests/devices_pci.py -k 'pci or attached' 2>&1)"
    rc=$?
    printf '%s\n' "$out" | show
    return "$rc"
}

# harness FILE TREE: one run of a harness against the checkout TREE
harness() {
    local out rc
    out="$(cd "$DIR" && REPO_DIR="$WORK/$2" timeout 300 python3 "harnesses/$1" 2>&1)"
    rc=$?
    printf '%s\n' "$out" | show
    return "$rc"
}

section "context repositories"
checkout qubes-core-qrexec core-qrexec-ctx none
echo "qubes-core-qrexec: $(git -C "$WORK/core-qrexec-ctx" rev-parse HEAD)"

for r in qubes-core-admin qubes-vmm-xen-stubdom-linux qubes-gui-agent-xen-hvm-stubdom; do
    checkout "$r" "$r-before" none
    checkout "$r" "$r-after" all
done
checkout qubes-core-admin qubes-core-admin-tests test

section "trees"
for r in qubes-core-admin qubes-vmm-xen-stubdom-linux qubes-gui-agent-xen-hvm-stubdom; do
    tree_check "$r" "$r-after"
done

section "qubes-core-admin unit tests"
expect fail "qubes-core-admin tests without the fixes" unit qubes-core-admin-tests
expect pass "qubes-core-admin tests with the fixes" unit qubes-core-admin-after

section "harness vchan_proxy_eagain_harness.py"
expect fail "vchan_proxy_eagain_harness.py before" harness vchan_proxy_eagain_harness.py qubes-vmm-xen-stubdom-linux-before
expect pass "vchan_proxy_eagain_harness.py after" harness vchan_proxy_eagain_harness.py qubes-vmm-xen-stubdom-linux-after

section "harness gui_agent_discard_harness.py"
expect fail "gui_agent_discard_harness.py before" harness gui_agent_discard_harness.py qubes-gui-agent-xen-hvm-stubdom-before
expect pass "gui_agent_discard_harness.py after" harness gui_agent_discard_harness.py qubes-gui-agent-xen-hvm-stubdom-after

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
