#!/bin/bash
# Runs every check of this bundle before and after the fixes. The exit status is
# 0 only when each "before" run fails and each "after" run passes.
#
# "before" is the base commit of trees.json (for qubes-infrastructure-mirrors it
# also has the test commit, which only the fixes make pass). "after" is the base
# with every patch. Each resulting tree is compared with trees.json.
#
# The checkouts in REPOS_DIR are only read: each run uses a shared clone in a
# scratch directory that is removed at the end.
#
# REPOS_DIR        checkouts of the repositories of trees.json, named like them
#                  (default: REPOS_ROOT, else the directory repos two levels
#                  above this script). A repository that is not there is taken
#                  from a directory repos next to REPOS_DIR.
# LIBDNF_UPSTREAM  libdnf checkout with the tag 0.55.2 (default: cloned from GitHub)
# VERIFY_TMP       directory for the scratch files, must allow running programs
#                  (default: TMPDIR, else /tmp), created when it is not there
#
# Needs: git, patch, python3 with jinja2, yaml, lxml and wrapt (aiohttp is
# installed into a scratch virtual environment when it is missing), rpmbuild and
# rpm, dash, perl, mtools, dosfstools, jq, sfdisk, flask and requests for
# Python, gcc with AddressSanitizer, pkg-config with glib-2.0 and gio-2.0,
# cmake, ssh-keygen and gpg.
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-${REPOS_ROOT:-$(cd "$DIR/../../repos" 2>/dev/null && pwd || echo /path/to/repos)}}"
[ -z "$VERIFY_TMP" ] || mkdir -p "$VERIFY_TMP" || exit 1
WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/verifyXXXXXXXXXX")"
export TMPDIR="$WORK/tmp"
mkdir "$TMPDIR" || exit 1
export PYTHONDONTWRITEBYTECODE=1
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
MISMATCHES=0
trap 'rm -rf "$WORK"' EXIT

json() { python3 -c "import json,sys; d=json.load(open('$DIR/trees.json')); $1"; }
base_of() { json "print(d['$1']['base_commit'])"; }
tip_tree_of() { json "print(d['$1']['tip_tree'])"; }
patches_of() { json "
for c in d['$1']['commits']:
    if '$2' in ('all', c['kind']): print('$DIR/' + c['patch'])"; }
section() { printf '\n######## %s\n' "$*"; }

repo_dir() { if [ -d "$REPOS_DIR/$1" ]; then echo "$REPOS_DIR/$1"; else echo "$(dirname "$REPOS_DIR")/repos/$1"; fi; }
# checkout REPO NAME KIND: shared clone at the base with the patches of KIND applied
checkout() {
    local repo="$1" name="$2" p
    git clone -q --shared --no-checkout "$(repo_dir "$repo")" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" || exit 1
    for p in $(patches_of "$repo" "$3"); do
        git -C "$WORK/$name" "${GIT_ID[@]}" am -q "$p" || { echo "cannot apply $p"; exit 1; }
    done
}
tree_check() {
    local got want
    got="$(git -C "$WORK/$2" rev-parse 'HEAD^{tree}')"
    want="$(tip_tree_of "$1")"
    if [ "$got" = "$want" ]; then echo "$1: tree $got matches trees.json"; else
        echo "$1: tree $got, trees.json has $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# expect fail|pass LABEL COMMAND...
expect() {
    local want="$1" label="$2" rc
    shift 2
    "$@"
    rc=$?
    if { [ "$want" = pass ] && [ "$rc" -eq 0 ]; } || { [ "$want" = fail ] && [ "$rc" -ne 0 ]; }; then
        echo ">>> $label: exit status $rc, as expected ($want)"
    else
        echo ">>> $label: exit status $rc, expected $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# check REPO RUNNER BEFORE-KIND: before and after runs
check() {
    local repo="$1" runner="$2" before="$3"
    section "$repo"
    checkout "$repo" "$repo-before" "$before"
    checkout "$repo" "$repo-after" all
    tree_check "$repo" "$repo-after"
    expect fail "$repo before" "$runner" "$repo-before"
    expect pass "$repo after" "$runner" "$repo-after"
}
# harness runners: the output is indented, and the scratch paths are shortened
indent() { sed "s|$WORK|<scratch>|g; s/^/    /"; }
perl_c() { perl -c "$1" 2>&1 | indent; return "${PIPESTATUS[0]}"; }
run_py() { REPO_DIR="$WORK/$1" PYTHON_BIN="$PYTHON" timeout 280 "$PYTHON" "harnesses/$2" 2>&1 | indent; return "${PIPESTATUS[0]}"; }

PYTHON=python3
if ! python3 -c 'import aiohttp, lxml' 2>/dev/null; then
    python3 -m venv --system-site-packages "$WORK/venv" && "$WORK/venv/bin/pip" install -q aiohttp lxml Jinja2 \
        || { echo "cannot install aiohttp and lxml"; exit 1; }
    PYTHON="$WORK/venv/bin/python"
fi

run_infra() { run_py "$1" infra_harness.py; }
run_mirrors() {
    ( cd "$WORK/$1" && set -o pipefail && timeout 280 "$PYTHON" -m unittest discover -s tests -t . 2>&1 \
        | grep -E '^(Ran|OK|FAILED|FAIL:|ERROR:)' | indent )
}
run_hwsetup() { run_py "$1" hwsetup_harness.py; }
run_meta() { run_py "$1" meta_harness.py; }
run_salt() { run_py "$1" salt_overrides_harness.py; }
run_libdnf() { REPO_DIR="$WORK/$1" timeout 280 bash harnesses/libdnf_harness.sh 2>&1 | grep -v '^     \(#\|$\|==\)' | indent; return "${PIPESTATUS[0]}"; }
run_secpack() { BASE_COMMIT="$(base_of qubes-secpack)" run_py "$1" secpack_harness.py; }

check qubes-infrastructure run_infra none
section "qubes-infrastructure: syntax of the helper scripts"
expect pass "sh -n builder-cleanup" dash -n "$WORK/qubes-infrastructure-after/build-infra/builder-cleanup"
expect pass "python3 -m py_compile trigger-iso-build.py" python3 -m py_compile "$WORK/qubes-infrastructure-after/build-infra/trigger-iso-build.py"
if [ -z "$LIBDNF_UPSTREAM" ]; then
    git clone -q --depth 1 --branch 0.55.2 https://github.com/rpm-software-management/libdnf.git "$WORK/libdnf-upstream" \
        && export LIBDNF_UPSTREAM="$WORK/libdnf-upstream"
fi
check qubes-infrastructure-mirrors run_mirrors test
section "qubes-infrastructure-mirrors: lint"
expect pass "black -l80 --check" python3 -m black -q -l80 --check "$WORK/qubes-infrastructure-mirrors-after/qubesmirror" "$WORK/qubes-infrastructure-mirrors-after/tests"
check tests-hw-setup run_hwsetup none
section "tests-hw-setup: syntax of the changed scripts"
for f in states/files/customboot-build states/files/service-control states/openqa-cmds/openqa-store-asset; do
    expect pass "sh -n $f" dash -n "$WORK/tests-hw-setup-after/$f"
done
expect pass "perl -c connect-serial-console" perl_c "$WORK/tests-hw-setup-after/states/files/connect-serial-console"
for f in states/thor/testbed_api.py states/thor/testbed-control states/openqa-cmds/gadget-control states/files/power-press; do
    expect pass "py_compile $f" python3 -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" "$WORK/tests-hw-setup-after/$f"
done
check qubes-meta-packages run_meta none
check qubes-mgmt-salt-base-overrides run_salt none
check qubes-libdnf run_libdnf none
section "qubes-librepo: the claim of the finding on CMAKE_SKIP_RPATH"
expect pass "CMAKE_SKIP_RPATH works after ADD_LIBRARY, so no patch" bash harnesses/cmake_skip_rpath.sh
check qubes-secpack run_secpack none

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
