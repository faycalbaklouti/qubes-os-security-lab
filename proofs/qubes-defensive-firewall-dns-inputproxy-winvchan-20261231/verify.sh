#!/bin/bash
# Runs every check of this bundle before and after the patches. The exit status
# is 0 only when each "before" run fails and each "after" run passes.
#
# "before" is the base commit of trees.json. "after" is the base with every
# patch of patches/<repository>/, applied with git am. The tree of each result
# is compared with trees.json. Two kinds of checks run:
#
#   unit tests   the tests of the patches, run on the base with only the test
#                patches (they must fail) and on the patched tree (they must
#                pass)
#   harnesses    the programs in harnesses/, which run the real code of the
#                patched files on the base and on the patched trees
#
# A "before" run must end with exit status 1 and print a failure line. Any
# other result, such as an import error, counts as unexpected.
#
# The checkouts are only read: each run uses a shared clone in a scratch
# directory that is removed at the end.
#
# REPOS_SEARCH_PATH  directories that hold checkouts of the repositories of
#                    trees.json, separated by colons. A repository is taken
#                    from the first directory that has it (default: the
#                    directory repos in the current directory).
# VERIFY_TMP         directory for the scratch files, must allow running
#                    programs, is created when missing and removed again when
#                    it was created here (default: TMPDIR, else /tmp)
#
# Needs: git, a C compiler with ASan, nft, and python3 with pytest, lxml,
# jinja2 and the libvirt bindings. The other Python modules are read from the
# checkouts.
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
    [ -z "$CREATED_TMP" ] || rmdir "$CREATED_TMP" 2> /dev/null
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
OUTFILE="$WORK/last.out"
REPOS=(qubes-core-admin qubes-core-agent-linux qubes-app-linux-input-proxy qubes-vmm-xen-windows-pvdrivers)

json() { python3 -c "import json; d=json.load(open('$DIR/trees.json')); $1"; }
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

# show: keeps the result lines of a run and hides the scratch directory
show() {
    sed -e "s|$DIR/||g" -e "s|$WORK|<scratch>|g" "$OUTFILE" \
        | grep -E '(ImportError|ModuleNotFoundError|^ok: |^FAIL: |^Ran |^OK|^FAILED|passed|failed)' \
        | cut -c1-200 | sed 's/^/    /'
}

# expect fail|pass LABEL COMMAND...
# The command leaves its output in $OUTFILE. fail means exit status 1 and a
# failure line in the output, so that an import error or a broken build does
# not count; 2 and higher are errors of the check itself.
expect() {
    local want="$1" label="$2" rc
    shift 2
    "$@" > "$OUTFILE" 2>&1
    rc=$?
    show
    if { [ "$want" = pass ] && [ "$rc" -eq 0 ]; } \
        || { [ "$want" = fail ] && [ "$rc" -eq 1 ] && grep -qE '^(FAIL|FAILED)|failed' "$OUTFILE"; }; then
        echo ">>> $label: exit status $rc, as expected ($want)"
    else
        echo ">>> $label: exit status $rc, expected $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}

# unit REPO TREE: the tests of the patches in TREE
unit() {
    local t="$WORK/$2"
    case "$1" in
    qubes-core-admin)
        cd "$t" && PYTHONPATH="test-packages:$WORK/core-qrexec-ctx" python3 -m pytest -p no:cacheprovider -q qubes/tests/firewall.py
        ;;
    qubes-core-agent-linux)
        cd "$t" && PYTHONPATH="test-packages" python3 -m unittest qubesagent.test_firewall
        ;;
    esac
}

# harness FILE ADMIN-TREE AGENT-TREE INPUT-PROXY-TREE: one run of a Python harness
harness() {
    cd "$DIR/harnesses" && \
        CORE_ADMIN="$WORK/$2" CORE_AGENT_LINUX="$WORK/$3" INPUT_PROXY="$WORK/$4" \
        CORE_QREXEC="$WORK/core-qrexec-ctx" timeout 600 python3 "$1"
}

# win_harness TREE: builds the real libxenvchan/io.c of TREE with stand-ins for
# the Windows headers and runs libxenvchan_write on a fake ring
win_harness() {
    local t="$WORK/$1" h="$DIR/harnesses" bin="$WORK/win-libxenvchan-write"
    local flags=(-g -fsanitize=address,undefined -D__MINGW32__ -I"$h/win-stubs" -I"$t/include")
    cc "${flags[@]}" -Wall -Wextra -Werror -c -o "$WORK/harness.o" "$h/win_libxenvchan_write.c" || return 2
    # the code under test is not ours: keep its warnings out of the build
    cc "${flags[@]}" -w -c -o "$WORK/io.o" "$t/src/libxenvchan/io.c" || return 2
    cc -fsanitize=address,undefined -o "$bin" "$WORK/harness.o" "$WORK/io.o" || return 2
    "$bin"
}

section "context repositories"
checkout qubes-core-qrexec core-qrexec-ctx none
echo "qubes-core-qrexec: $(base_of qubes-core-qrexec)"

for r in "${REPOS[@]}"; do
    checkout "$r" "$r-before" none
    checkout "$r" "$r-tests" test
    checkout "$r" "$r-after" all
done

section "trees"
for r in "${REPOS[@]}"; do
    tree_check "$r" "$r-after"
done

for r in qubes-core-admin qubes-core-agent-linux; do
    section "$r unit tests"
    expect fail "$r tests without the fix" unit "$r" "$r-tests"
    expect pass "$r tests with the fix" unit "$r" "$r-after"
done

section "harness h01_firewall_rule_to_nft.py"
expect fail "h01 before" harness h01_firewall_rule_to_nft.py qubes-core-admin-before qubes-core-agent-linux-before qubes-app-linux-input-proxy-before
expect pass "h01 after" harness h01_firewall_rule_to_nft.py qubes-core-admin-after qubes-core-agent-linux-after qubes-app-linux-input-proxy-after

section "harness h02_input_proxy_name.py"
expect fail "h02 before" harness h02_input_proxy_name.py qubes-core-admin-before qubes-core-agent-linux-before qubes-app-linux-input-proxy-before
expect pass "h02 after" harness h02_input_proxy_name.py qubes-core-admin-after qubes-core-agent-linux-after qubes-app-linux-input-proxy-after

section "harness win_libxenvchan_write.c"
expect fail "win_libxenvchan_write before" win_harness qubes-vmm-xen-windows-pvdrivers-before
expect pass "win_libxenvchan_write after" win_harness qubes-vmm-xen-windows-pvdrivers-after

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
