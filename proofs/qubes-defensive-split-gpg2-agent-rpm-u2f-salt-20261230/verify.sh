#!/bin/bash
# Runs every test of this directory before and after the fixes. Output goes to
# stdout. The exit status is 0 only when every check behaves as expected: each
# "before" run fails and each "after" run passes.
#
# "before" is the base commit of trees.json with only the test patches
# (kind "test"). "after" is the base commit with all patches. The checkouts in
# REPOS_DIR are not modified except for temporary git worktrees that are
# removed at the end. All scratch files, including the temporary files of the
# tests, go to one temporary directory (TMPDIR is set to a directory in it)
# that is removed at the end.
#
# REPOS_DIR          directory with checkouts of qubes-app-linux-split-gpg2,
#                    qubes-core-agent-linux, qubes-rpm-oxide,
#                    qubes-app-linux-pdf-converter, qubes-app-u2f and
#                    qubes-mgmt-salt-dom0-qvm. Every base commit of trees.json
#                    has to be in them. Default: ../repos next to this directory.
# QUBES_RPC_INCLUDE  directory with libqubes-rpc-filecopy.h (qubes-utils-devel,
#                    or qrexec-lib of qubes-linux-utils), for the tar2qfile test.
#                    Default: /usr/include
# PYTEST_PYTHON      python3 with pytest, pytest-asyncio, fido2 and pylint
#                    (default python3), for qubes-app-u2f.
# RPM_INCLUDE        directory with rpm/*.h for qubes-rpm-oxide
#                    (default /usr/include).
# RPM_LIBDIR         directory with librpm.so and librpmio.so
#                    (default: not set, the linker default is used).
# CARGO              cargo to use for qubes-rpm-oxide (default cargo). The
#                    build directories are in a temporary directory and are
#                    removed after each run. RUSTFLAGS caps lints, because the base commit
#                    of qubes-rpm-oxide does not build with recent compilers
#                    otherwise (forbid(deprecated) and u32::max_value).
#
# Needs: git, gcc, python3 with unittest, gpg, shellcheck, cargo and the rpm
# development files for qubes-rpm-oxide, mypy and pylint for the lint step.
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-$DIR/../repos}"
QUBES_RPC_INCLUDE="${QUBES_RPC_INCLUDE:-/usr/include}"
PYTEST_PYTHON="${PYTEST_PYTHON:-python3}"
RPM_INCLUDE="${RPM_INCLUDE:-/usr/include}"
CARGO="${CARGO:-cargo}"
WORK="$(mktemp -d)"
TMP="$WORK/tmp"
mkdir "$TMP" || exit 1
export TMPDIR="$TMP"
export PYTHONDONTWRITEBYTECODE=1
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
MISMATCHES=0
cleanup() {
    for w in "$TMP"/wt/*; do
        [ -d "$w" ] || continue
        git -C "$w" worktree remove --force "$w" 2> /dev/null
    done
    for r in $(python3 -c "import json; print(*json.load(open('$DIR/trees.json')))"); do
        git -C "$REPOS_DIR/$r" worktree prune 2> /dev/null
    done
    rm -rf "$WORK"
}
trap cleanup EXIT

section() { printf '\n######## %s\n' "$*"; }
base_of() { python3 -c "import json; print(json.load(open('$DIR/trees.json'))['$1']['base_commit'])"; }
tree_of() { python3 -c "import json; print(json.load(open('$DIR/trees.json'))['$1']['commits'][-1]['tree'])"; }
# patches_of REPO KIND: patch files of the kind (fix, test or all) in order
patches_of() {
    python3 -c "
import json
for c in json.load(open('$DIR/trees.json'))['$1']['commits']:
    if '$2' in ('all', c['kind']):
        print('$DIR/' + c['patch'])"
}
# worktree REPO NAME KIND: scratch worktree at the base of REPO with the patches of KIND applied
worktree() {
    local repo="$1" name="$2" p
    git -C "$REPOS_DIR/$repo" worktree add -q --detach "$TMP/wt/$name" "$(base_of "$repo")" || exit 1
    for p in $(patches_of "$repo" "$3"); do
        git -C "$TMP/wt/$name" "${GIT_ID[@]}" am -q "$p" || { echo "cannot apply $p"; exit 1; }
    done
}
tree_check() {
    local got want
    got="$(git -C "$TMP/wt/$2" rev-parse 'HEAD^{tree}')"
    want="$(tree_of "$1")"
    if [ "$got" = "$want" ]; then echo "$1: tree $got matches trees.json"; else
        echo "$1: tree $got, trees.json has $want"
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
in_dir() { local d="$1"; shift; (cd "$d" && "$@"); }
# before_after REPO LABEL COMMAND...: the command fails with the test patches only and passes with all patches
before_after() {
    local repo="$1" label="$2"
    shift 2
    worktree "$repo" "$repo-before" test
    worktree "$repo" "$repo-after" all
    tree_check "$repo" "$repo-after"
    # separate build directories, a shared one reuses the binaries of the first run
    CARGO_TARGET_DIR="$TMP/target-before" expect fail "$label (before, tests only)" in_dir "$TMP/wt/$repo-before" "$@"
    rm -rf "$TMP/target-before"
    CARGO_TARGET_DIR="$TMP/target-after" expect pass "$label (after)" in_dir "$TMP/wt/$repo-after" "$@"
    rm -rf "$TMP/target-after"
}

section "qubes-app-linux-split-gpg2: allow_keygen keeps generated keys"
before_after qubes-app-linux-split-gpg2 "TC_Config" python3 -m unittest splitgpg2.test_server.TC_Config
expect pass "split-gpg2 mypy --strict" in_dir "$TMP/wt/qubes-app-linux-split-gpg2-after" mypy --strict splitgpg2

section "qubes-core-agent-linux: GetImageRGBA, setup-ip, qvm-connect-tcp, tar2qfile"
export QUBES_RPC_INCLUDE
before_after qubes-core-agent-linux "unittest" python3 -m unittest qubesagent.test_getimgrgba_frames \
    qubesagent.test_setup_ip qubesagent.test_qvm_connect_tcp qubesagent.test_tar2qfile
expect pass "existing GetImageRGBA tests" in_dir "$TMP/wt/qubes-core-agent-linux-after" python3 -m unittest qubesagent.test_getimgrgba
expect pass "shellcheck" in_dir "$TMP/wt/qubes-core-agent-linux-after" shellcheck network/setup-ip network/qvm-connect-tcp qubes-rpc/qubes.GetImageRGBA

section "qubes-rpm-oxide: signature header size, alternative payload digest"
export CFLAGS="-I$RPM_INCLUDE"
export RUSTFLAGS="--cap-lints warn ${RPM_LIBDIR:+-L $RPM_LIBDIR}"
before_after qubes-rpm-oxide "cargo test" "$CARGO" test -q -p rpm-parser -p rpm-writer --all-features

section "qubes-app-linux-pdf-converter: page failures, repeated runs"
before_after qubes-app-linux-pdf-converter "unittest" python3 -m unittest qubespdfconverter.tests.test_server \
    qubespdfconverter.tests.test_client.TC_ClientCancel

section "qubes-app-u2f: CBOR response command, multi-key assertions"
before_after qubes-app-u2f "pytest" "$PYTEST_PYTHON" -m pytest -q qubesctap/tests/test_hidemu.py qubesctap/tests/test_qctap_proxy.py

section "qubes-mgmt-salt-dom0-qvm: qvm module and state"
before_after qubes-mgmt-salt-dom0-qvm "unittest" python3 -m unittest discover -s unit-tests

section "lint on the final trees"
expect pass "split-gpg2 pylint" in_dir "$TMP/wt/qubes-app-linux-split-gpg2-after" pylint splitgpg2
expect pass "rpm-oxide cargo fmt" in_dir "$TMP/wt/qubes-rpm-oxide-after" "$CARGO" fmt --all -- --check
# The base commits of these two repositories already have one pylint message
# each, so the output is shown but does not count.
in_dir "$TMP/wt/qubes-app-linux-pdf-converter-after" pylint qubespdfconverter
in_dir "$TMP/wt/qubes-app-u2f-after" "$PYTEST_PYTHON" -m pylint --reports=n qubesctap/client

section "leftovers"
leftovers="$(find "$TMP" -mindepth 1 -maxdepth 1 ! -name wt)"
if [ -z "$leftovers" ]; then echo "nothing left in TMPDIR besides the worktrees"; else
    echo "left in TMPDIR: $leftovers"
    MISMATCHES=$((MISMATCHES + 1))
fi

section "result"
if [ "$MISMATCHES" -eq 0 ]; then echo "all checks as expected"; else echo "$MISMATCHES check(s) not as expected"; fi
[ "$MISMATCHES" -eq 0 ]
