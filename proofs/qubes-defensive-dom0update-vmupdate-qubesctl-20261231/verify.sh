#!/bin/bash
# Runs every check of this bundle before and after the patches. The exit status
# is 0 only when each "before" run fails and each "after" run passes.
#
# "before" is the base commit of trees.json. "after" is the base with every
# patch of patches/<repository>/, applied with git am. The tree of each result
# is compared with trees.json. Three kinds of checks run:
#
#   unit tests   the tests of the patches, run on the base with only the test
#                patches (they must fail) and on the patched tree (they must
#                pass)
#   harnesses    the programs in harnesses/, which run the real code of the
#                patched files on the base and on the patched trees. Commands
#                of other components, such as qvm-run and apt-get, are
#                stand-ins
#   syntax       bash -n on the shell scripts the patches change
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
# Needs: git, bash, and python3 with pytest, PyYAML and the dependencies of
# qubes-core-admin-client. The Python modules of the repositories are read
# from the checkouts, the Salt libraries are not needed.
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
REPOS=(qubes-core-admin-linux qubes-core-agent-linux qubes-mgmt-salt)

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

# show: prints the result lines of a run (all lines of a harness, which prints
# only what it checks) and hides the scratch directory
show() {
    sed -e "s|$DIR/||g" -e "s|$WORK/tmp/[^/ ]*|<tmp>|g" -e "s|$WORK|<scratch>|g" "$OUTFILE" \
        | { if [ "$SHOW_ALL" = 1 ]; then grep -v '^[[:space:]]*$'; else grep -E '^FAILED |^[0-9]+ (passed|failed)'; fi; } \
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

# unit TREE: the tests of vmupdate in TREE
unit() {
    cd "$WORK/$1" && PYTHONPATH="$WORK/core-admin-client" \
        python3 -m pytest -p no:cacheprovider -q --basetemp="$WORK/pytest-$1" vmupdate/tests
}

# harness FILE ADMIN-LINUX-TREE AGENT-TREE SALT-TREE: one run of a harness
harness() {
    cd "$DIR/harnesses" && \
        CORE_ADMIN_LINUX="$WORK/$2" CORE_AGENT_LINUX="$WORK/$3" QUBES_MGMT_SALT="$WORK/$4" \
        CORE_ADMIN_CLIENT="$WORK/core-admin-client" timeout 600 python3 "$1"
}

# syntax: bash -n on the shell scripts that the patches change
syntax() {
    bash -n "$WORK/qubes-core-admin-linux-after/dom0-updates/qubes-dom0-update" \
        && bash -n "$WORK/qubes-core-agent-linux-after/package-managers/upgrades-installed-check" \
        && bash -n "$WORK/qubes-mgmt-salt-after/qubes.SaltLinuxVM" \
        && echo "ok: the shell scripts parse"
}

section "context repositories"
checkout qubes-core-admin-client core-admin-client none
echo "qubes-core-admin-client: $(base_of qubes-core-admin-client)"

for r in "${REPOS[@]}"; do
    checkout "$r" "$r-before" none
    checkout "$r" "$r-tests" test
    checkout "$r" "$r-after" all
done

section "trees"
for r in "${REPOS[@]}"; do
    tree_check "$r" "$r-after"
done

section "qubes-core-admin-linux unit tests"
expect fail "tests without the fix" unit qubes-core-admin-linux-tests
expect pass "tests with the fix" unit qubes-core-admin-linux-after

HARNESSES=(h01_dom0_update_progress.py h02_vmupdate_transfer.py h03_upgrades_check_dist_upgrade.py h04_salt_runner_and_rpc.py)
for h in "${HARNESSES[@]}"; do
    section "harness $h"
    SHOW_ALL=1 expect fail "${h%%_*} before" harness "$h" qubes-core-admin-linux-before qubes-core-agent-linux-before qubes-mgmt-salt-before
    SHOW_ALL=1 expect pass "${h%%_*} after" harness "$h" qubes-core-admin-linux-after qubes-core-agent-linux-after qubes-mgmt-salt-after
done

section "shell syntax"
SHOW_ALL=1 expect pass "bash -n on the patched scripts" syntax

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
