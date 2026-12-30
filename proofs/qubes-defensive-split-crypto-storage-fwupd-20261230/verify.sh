#!/bin/bash
# Runs every check of this directory before and after the fixes. Output goes to
# stdout. The exit status is 0 only when every check behaves as expected: each
# "before" run fails and each "after" run passes.
#
# The script applies the patches of this directory to scratch worktrees at the
# bases of trees.json and leaves the checkouts alone.
#
# REPOS_DIR     directory with checkouts of qubes-app-u2f,
#               qubes-app-linux-split-gpg2, qubes-app-linux-split-gpg,
#               qubes-app-linux-split-ssh, qubes-core-admin, qubes-core-qrexec,
#               qubes-core-admin-client, qubes-core-admin-linux and
#               qubes-fwupd. Every base commit of trees.json has to be in them.
#               Default: ../repos next to this directory.
# FWUPD_TARBALL optional, a local fwupd-2.0.16.tar.xz. Without it the script
#               downloads it.
# PR_CHECK      set to 1 to also check that the open pull requests of
#               qubes-app-linux-split-gpg2 (43) and qubes-app-linux-split-ssh (3)
#               still apply on top of the patches here. Needs network access.
#
# Needs: git, gcc, make, patch, python3 with pytest, pytest-asyncio, python
# fido2 (1.x), black, pylint and mypy, the Python packages of qubes-core-admin
# (jinja2, lxml, docutils, yaml), gpg, ssh-agent and ssh-add, shellcheck, tar
# and xz, curl, and unshare with user namespaces.
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-$DIR/../repos}"
TMP="$(mktemp -d)"
export PYTHONDONTWRITEBYTECODE=1
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
FWUPD_VERSION=2.0.16
FWUPD_SHA256=79cce6b61d9ea531de0ef3b13e7f2682c699901b11f410b2ed91192618e1620e
FWUPD_URL="https://github.com/fwupd/fwupd/releases/download/$FWUPD_VERSION/fwupd-$FWUPD_VERSION.tar.xz"
MISMATCHES=0
trap 'for w in "$TMP"/wt/*; do [ -d "$w" ] && git -C "$w" worktree remove --force "$w" 2> /dev/null; done; rm -rf "$TMP"' EXIT

section() { printf '\n######## %s\n' "$*"; }
base_of() { python3 -c "import json; print(json.load(open('$DIR/trees.json'))['$1']['base_commit'])"; }
tree_of() { python3 -c "import json; print(json.load(open('$DIR/trees.json'))['$1']['commits'][-1]['tree'])"; }

# worktree REPO NAME PATCH...: scratch worktree at the base of REPO with the patches applied
worktree() {
    local repo="$1" name="$2"
    shift 2
    git -C "$REPOS_DIR/$repo" worktree add -q --detach "$TMP/wt/$name" "$(base_of "$repo")" || exit 1
    for p in "$@"; do
        git -C "$TMP/wt/$name" "${GIT_ID[@]}" am -q "$DIR/$p" || { echo "cannot apply $p"; exit 1; }
    done
}
tree_check() {
    local repo="$1" name="$2" got want
    got="$(git -C "$TMP/wt/$name" rev-parse 'HEAD^{tree}')"
    want="$(tree_of "$repo")"
    if [ "$got" = "$want" ]; then echo "$repo: tree $got matches trees.json"; else
        echo "$repo: tree $got, trees.json has $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# expect fail|pass LABEL COMMAND...: runs the command and compares its exit status with the expectation
expect() {
    local want="$1" label="$2" rc
    shift 2
    "$@"
    rc=$?
    if { [ "$want" = pass ] && [ "$rc" -eq 0 ]; } || { [ "$want" = fail ] && [ "$rc" -ne 0 ]; }; then
        echo "[exit $rc] as expected: $label"
    else
        echo "[exit $rc] NOT as expected, wanted $want: $label"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# pytest_in WORKTREE PYTHONPATH ARGS...: pytest, only the lines about test outcomes
pytest_in() {
    local wt="$TMP/wt/$1" pp="$2" rc
    shift 2
    (cd "$wt" && PYTHONPATH="$pp" QUBES_TEST=1 python3 -m pytest -p no:cacheprovider -v --basetemp "$TMP/pt-$$-$RANDOM" "$@" > "$TMP/pytest.out" 2>&1)
    rc=$?
    grep -E ' (PASSED|FAILED|ERROR)|^(FAILED|ERROR) |[0-9]+ (passed|failed)' "$TMP/pytest.out" | sed -E 's/ +\[ *[0-9]+%\]//'
    return $rc
}
# failing_tests WORKTREE PYTHONPATH ARGS...: sorted list of the tests that fail
failing_tests() {
    local wt="$TMP/wt/$1" pp="$2"
    shift 2
    (cd "$wt" && PYTHONPATH="$pp" python3 -m pytest -p no:cacheprovider -q -rf --basetemp "$TMP/pt-$$-$RANDOM" "$@" 2>&1 | grep '^FAILED ' | sed -E 's/ - .*//' | sort)
}
mypy_messages() {
    local wt="$TMP/wt/$1" pp="$2"
    shift 2
    (cd "$wt" && PYTHONPATH="$pp" python3 -m mypy "$@" 2>&1 | grep -E ': (error|warning)' | sed -E 's/:[0-9]+:/:/' | sort | uniq -c)
}

mkdir -p "$TMP/wt"

section "versions"
git --version
gcc --version | head -1
python3 --version
python3 -m pytest --version
python3 -c "import fido2; print('python fido2', fido2.__version__)"
black --version
python3 -m pylint --version | head -1
python3 -m mypy --version
shellcheck --version | grep '^version'
gpg --version | head -1
ssh -V 2>&1

section "1. qubes-app-u2f: malformed responses from the key qube"
worktree qubes-app-u2f u2f-base
worktree qubes-app-u2f u2f-before 01b-*.patch
worktree qubes-app-u2f u2f-after 01a-*.patch 01b-*.patch
tree_check qubes-app-u2f u2f-after
U2F_TESTS=(qubesctap/tests/test_protocol.py qubesctap/tests/test_qctap_proxy.py qubesctap/tests/test_hidemu.py)
echo "--- touched test modules, tests only (fix not applied)"
expect fail "the new tests fail without the fix" pytest_in u2f-before "" "${U2F_TESTS[@]}"
echo "--- touched test modules, fix applied"
expect pass "the touched test modules pass with the fix" pytest_in u2f-after "" "${U2F_TESTS[@]}"
echo "--- whole suite, failures compared with the base"
failing_tests u2f-base "" qubesctap/tests > "$TMP/u2f-fail-base"
failing_tests u2f-after "" qubesctap/tests > "$TMP/u2f-fail-after"
cat "$TMP/u2f-fail-after"
expect pass "the fix adds no failing test (the failures above are also on the base)" diff "$TMP/u2f-fail-base" "$TMP/u2f-fail-after"
echo "--- pylint messages with the repository's .pylintrc, base and fix"
for n in base after; do (cd "$TMP/wt/u2f-$n" && python3 -m pylint --rcfile=.pylintrc --msg-template='{path}: {msg_id} {symbol}' qubesctap 2>&1 | grep -E '^[A-Za-z0-9_./-]+: [CRWEF][0-9]+ ' | sort | uniq -c > "$TMP/u2f-pylint-$n"); done
cat "$TMP/u2f-pylint-after"
expect pass "the fix adds no pylint message" diff "$TMP/u2f-pylint-base" "$TMP/u2f-pylint-after"
echo "--- mypy"
expect pass "mypy is clean" bash -c "cd '$TMP/wt/u2f-after' && python3 -m mypy qubesctap 2>&1 | tail -1; exit \${PIPESTATUS[0]}"

section "2a. qubes-app-linux-split-gpg2: escape_D() and unescape_D() agree on case"
worktree qubes-app-linux-split-gpg2 g2-before 02b-1-*.patch
worktree qubes-app-linux-split-gpg2 g2-after 02a-1-*.patch 02b-1-*.patch
tree_check qubes-app-linux-split-gpg2 g2-after
G2_TEST=splitgpg2.test_server.TC_Server.test_020_escape_D_round_trip
echo "--- new test, fix not applied"
expect fail "the round trip fails without the fix" bash -c "cd '$TMP/wt/g2-before' && python3 -m unittest $G2_TEST 2>&1 | grep -E '^(ValueError|OK|FAILED|Ran)'; exit \${PIPESTATUS[0]}"
echo "--- new test, fix applied"
expect pass "the round trip works with the fix" bash -c "cd '$TMP/wt/g2-after' && python3 -m unittest $G2_TEST 2>&1 | grep -E '^(ValueError|OK|FAILED|Ran)'; exit \${PIPESTATUS[0]}"
echo "--- whole test suite, fix applied"
expect pass "the splitgpg2 tests pass" bash -c "cd '$TMP/wt/g2-after' && python3 -m unittest discover -p 'test_*.py' -s splitgpg2 -t . 2>&1 | tail -3; exit \${PIPESTATUS[0]}"
echo "--- pylint and mypy --strict"
expect pass "pylint rates 10.00/10" bash -c "cd '$TMP/wt/g2-after' && python3 -m pylint splitgpg2 2>&1 | tail -3; exit \${PIPESTATUS[0]}"
expect pass "mypy --strict is clean" bash -c "cd '$TMP/wt/g2-after' && python3 -m mypy --strict splitgpg2 2>&1 | tail -1; exit \${PIPESTATUS[0]}"

section "2b. qubes-app-linux-split-gpg: gpg-server refuses the TOFU trust models"
worktree qubes-app-linux-split-gpg g1-before
worktree qubes-app-linux-split-gpg g1-after 02a-2-*.patch 02b-2-*.patch
tree_check qubes-app-linux-split-gpg g1-after
for n in before after; do make -C "$TMP/wt/g1-$n/src" > "$TMP/make-g1-$n.log" 2>&1 || { echo "build of $n failed"; cat "$TMP/make-g1-$n.log"; MISMATCHES=$((MISMATCHES + 1)); }; done
echo "--- gpg-server with a signed message and --trust-model=MODEL, fix not applied"
expect fail "tofu.db is created without the fix" python3 "$DIR/check_split_gpg_tofu.py" "$TMP/wt/g1-before/src/gpg-server"
echo "--- gpg-server with a signed message and --trust-model=MODEL, fix applied"
expect pass "tofu.db is not created, pgp still works" python3 "$DIR/check_split_gpg_tofu.py" "$TMP/wt/g1-after/src/gpg-server"
echo "--- qubes-gpg-client rejects the option before it connects"
for m in tofu TOFU tofu+pgp; do
    expect pass "the client refuses --trust-model $m" bash -c "QUBES_GPG_DOMAIN=bogus '$TMP/wt/g1-after/src/gpg-client' --trust-model '$m' --list-keys 2>&1 | grep -q 'Forbidden trust model: $m'"
done
expect pass "the integration test module is valid Python" python3 -m py_compile "$TMP/wt/g1-after/tests/splitgpg/tests.py"

section "2c. qubes-app-linux-split-ssh: enroll keeps the ssh-add options and creates a 0700 directory"
worktree qubes-app-linux-split-ssh ssh-before
worktree qubes-app-linux-split-ssh ssh-after 02a-3-*.patch 02b-3-*.patch
tree_check qubes-app-linux-split-ssh ssh-after
echo "--- split-ssh enroll with a real ssh-agent, fix not applied"
expect fail "the option file is lost and the directory is 0755 without the fix" "$DIR/check_split_ssh_enroll.sh" "$TMP/wt/ssh-before/src/split-ssh"
echo "--- split-ssh enroll with a real ssh-agent, fix applied"
expect pass "the option file is kept and applied, the directory is 0700" "$DIR/check_split_ssh_enroll.sh" "$TMP/wt/ssh-after/src/split-ssh"
for n in before after; do (cd "$TMP/wt/ssh-$n" && shellcheck -x src/* qubes-rpc/qubes.SshAgent 2>&1 | grep -E '^In .* line' | sed -E 's/ line [0-9]+://' | sort | uniq -c > "$TMP/ssh-shellcheck-$n"); done
cat "$TMP/ssh-shellcheck-after"
expect pass "the fix adds no shellcheck finding" diff "$TMP/ssh-shellcheck-before" "$TMP/ssh-shellcheck-after"
expect pass "the integration test is black-clean at -l80" bash -c "cd '$TMP/wt/ssh-after' && black -l80 --check tests/splitssh/tests.py 2>&1 | tail -1"

section "3. qubes-core-admin: ephemeral-storage of a preload, private-changes, import_volume()"
CA_PYTHONPATH="test-packages:$REPOS_DIR/qubes-core-qrexec"
worktree qubes-core-admin ca-base
worktree qubes-core-admin ca-before 03b-1-*.patch 03b-2-*.patch 03b-3-*.patch
worktree qubes-core-admin ca-after 03a-1-*.patch 03b-1-*.patch 03a-2-*.patch 03b-2-*.patch 03a-3-*.patch 03b-3-*.patch
tree_check qubes-core-admin ca-after
for w in ca-base ca-before ca-after; do (cd "$TMP/wt/$w" && python3 setup.py -q egg_info --egg-base test-packages > /dev/null 2>&1); done
NEW_TESTS=(
    "qubes/tests/vm/dispvm.py::TC_00_DispVM::test_034_is_preload_outdated_ephemeral_storage"
    "qubes/tests/devices_block.py::TC_00_Block::test_034_list_attached_private_changes"
    "qubes/tests/storage_lvm.py::TC_04_FakeLvm::test_023_import_volume_other_volume_group"
    "qubes/tests/storage_lvm.py::TC_04_FakeLvm::test_024_import_volume_same_pool"
)
echo "--- new tests, fixes not applied"
expect fail "the new tests fail without the fixes" pytest_in ca-before "$CA_PYTHONPATH" "${NEW_TESTS[@]}"
echo "--- new tests, fixes applied"
expect pass "the new tests pass with the fixes" pytest_in ca-after "$CA_PYTHONPATH" "${NEW_TESTS[@]}"
echo "--- test modules of the touched code, fixes applied"
expect pass "the touched test modules pass" pytest_in ca-after "$CA_PYTHONPATH" qubes/tests/vm/dispvm.py qubes/tests/devices_block.py qubes/tests/storage_lvm.py
CHANGED=(qubes/vm/dispvm.py qubes/ext/block.py qubes/storage/lvm.py
    qubes/tests/vm/dispvm.py qubes/tests/devices_block.py qubes/tests/storage_lvm.py)
echo "--- black -l80 on the changed files"
expect pass "black is clean" bash -c "cd '$TMP/wt/ca-after' && black -l80 --check ${CHANGED[*]} 2>&1"
echo "--- pylint on the changed files"
expect pass "pylint rates 10.00/10" bash -c "cd '$TMP/wt/ca-after' && PYTHONPATH='$CA_PYTHONPATH' python3 -m pylint ${CHANGED[*]} 2>&1 | tail -3; exit \${PIPESTATUS[0]}"
echo "--- mypy on the changed code, base and fixes"
MYPY_ARGS=(--ignore-missing-imports --exclude tests/ qubes/vm/dispvm.py qubes/ext/block.py qubes/storage/lvm.py)
mypy_messages ca-base "$CA_PYTHONPATH" "${MYPY_ARGS[@]}" > "$TMP/ca-mypy-base"
mypy_messages ca-after "$CA_PYTHONPATH" "${MYPY_ARGS[@]}" > "$TMP/ca-mypy-after"
cat "$TMP/ca-mypy-after"
expect pass "the fixes add no mypy message (the one above is also on the base)" diff "$TMP/ca-mypy-base" "$TMP/ca-mypy-after"

section "4a. qubes-fwupd: refresh check and tty read errors (patches 0013 and 0014 of the package)"
if [ -n "$FWUPD_TARBALL" ]; then cp "$FWUPD_TARBALL" "$TMP/fwupd.tar.xz"; else curl -sSfL -o "$TMP/fwupd.tar.xz" "$FWUPD_URL"; fi
echo "$FWUPD_SHA256  $TMP/fwupd.tar.xz" | sha256sum -c - | sed "s|$TMP/||"
worktree qubes-fwupd fw-pkg 04a-1-*.patch 04b-1-*.patch
tree_check qubes-fwupd fw-pkg
# fw_tree NAME PATCH...: contrib/qubes of the release with the given package patches applied in order
fw_tree() {
    local name="$1"
    shift
    mkdir -p "$TMP/fw-$name"
    tar -xf "$TMP/fwupd.tar.xz" -C "$TMP/fw-$name" "fwupd-$FWUPD_VERSION/contrib/qubes"
    (
        cd "$TMP/fw-$name/fwupd-$FWUPD_VERSION" || exit 1
        git init -q && git add -A && git "${GIT_ID[@]}" commit -q -m release || exit 1
        for p in "$@"; do git "${GIT_ID[@]}" am -q "$TMP/wt/fw-pkg/$p" || { echo "cannot apply $p"; exit 1; }; done
    ) || exit 1
}
SPEC_PATCHES=$(sed -n 's/^Patch[0-9]*: *//p' "$TMP/wt/fw-pkg/fwupd.spec.in")
echo "patches of the spec, in order:"
echo "$SPEC_PATCHES"
BEFORE_PATCHES=$(echo "$SPEC_PATCHES" | grep -v '^0013-')
# shellcheck disable=SC2086
fw_tree before $BEFORE_PATCHES
# shellcheck disable=SC2086
fw_tree after $SPEC_PATCHES
fw_test() {
    (
        cd "$TMP/fw-$1/fwupd-$FWUPD_VERSION/contrib/qubes" || exit 1
        python3 -m unittest -v test.test_qubes_fwupdmgr > "$TMP/fw-$1.out" 2>&1
        rc=$?
        grep -E '(refresh_metadata_checks_output|get_dom0_updates_read_error)|^(Ran|OK|FAILED)|Error:' "$TMP/fw-$1.out" | sed -E 's/ \(test\.[^)]*\)//'
        exit "$rc"
    )
}
echo "--- unit tests of contrib/qubes, fix patch not applied"
expect fail "the new tests fail without patch 0013" fw_test before
echo "--- unit tests of contrib/qubes, both patches applied"
expect pass "the unit tests pass with patch 0013" fw_test after

section "4b. qubes-core-admin-linux: transfer_agent() removes its archive directory"
CAL_PYTHONPATH="$REPOS_DIR/qubes-core-admin-client"
worktree qubes-core-admin-linux cal-base
worktree qubes-core-admin-linux cal-before 04b-2-*.patch
worktree qubes-core-admin-linux cal-after 04a-2-*.patch 04b-2-*.patch
tree_check qubes-core-admin-linux cal-after
echo "--- new test, fix not applied"
# TMPDIR only for these two runs: the unfixed transfer_agent() leaves its directory in it, and $TMP is removed on exit
TMPDIR="$TMP" expect fail "the archive directory is left behind without the fix" pytest_in cal-before "$CAL_PYTHONPATH" vmupdate/tests/test_qube_connection.py
echo "--- new test, fix applied"
TMPDIR="$TMP" expect pass "the archive directory is removed with the fix" pytest_in cal-after "$CAL_PYTHONPATH" vmupdate/tests/test_qube_connection.py
echo "--- whole vmupdate suite, fix applied"
expect pass "the vmupdate tests pass" pytest_in cal-after "$CAL_PYTHONPATH" vmupdate/tests
echo "--- black -l80, pylint, mypy"
expect pass "black is clean" bash -c "cd '$TMP/wt/cal-after' && black -l80 --check vmupdate 2>&1 | tail -1"
expect pass "pylint rates 10.00/10" bash -c "cd '$TMP/wt/cal-after' && python3 -m pylint vmupdate 2>&1 | tail -3; exit \${PIPESTATUS[0]}"
mypy_messages cal-base "$CAL_PYTHONPATH" --ignore-missing-imports vmupdate > "$TMP/cal-mypy-base"
mypy_messages cal-after "$CAL_PYTHONPATH" --ignore-missing-imports vmupdate > "$TMP/cal-mypy-after"
cat "$TMP/cal-mypy-after"
expect pass "the fix adds no mypy message (the one above is also on the base)" diff "$TMP/cal-mypy-base" "$TMP/cal-mypy-after"

if [ "$PR_CHECK" = 1 ]; then
    section "5. open pull requests on top of the patches"
    pr_apply() { # REPO WORKTREE NUMBER
        curl -sSfL -o "$TMP/pr-$3.diff" "https://github.com/QubesOS/$1/pull/$3.diff" || return 2
        git -C "$TMP/wt/$2" apply --check "$TMP/pr-$3.diff"
    }
    expect pass "qubes-app-linux-split-gpg2 pull request 43 applies" pr_apply qubes-app-linux-split-gpg2 g2-after 43
    expect pass "qubes-app-linux-split-ssh pull request 3 applies" pr_apply qubes-app-linux-split-ssh ssh-after 3
fi

section "result"
if [ "$MISMATCHES" -eq 0 ]; then echo "ALL CHECKS BEHAVED AS EXPECTED"; else echo "$MISMATCHES CHECKS DID NOT BEHAVE AS EXPECTED"; fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
