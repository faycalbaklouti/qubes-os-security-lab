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
# REPOS_DIR  directory with checkouts of qubes-app-linux-split-gpg,
#            qubes-app-linux-usb-proxy, qubes-app-linux-input-proxy,
#            qubes-core-agent-linux, qubes-builderv2 and qubes-mgmt-salt.
#            Every base commit of trees.json has to be in them.
#            Default: ../repos next to this directory.
# PYTEST     python3 with pytest, docker and podman (default python3), for
#            the qubes-builderv2 tests.
#
# Needs: git, gcc, make, python3 with unittest, bash, gpg, shellcheck, black
# and an AddressSanitizer and UBSan runtime for the sanitizer run.
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-$DIR/../repos}"
PYTEST="${PYTEST:-python3}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/verifyXXXXXXXXXX")"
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
    expect fail "$label (before, tests only)" in_dir "$TMP/wt/$repo-before" "$@"
    expect pass "$label (after)" in_dir "$TMP/wt/$repo-after" "$@"
}

section "qubes-app-linux-split-gpg: command header read in a loop, complete frames, auto-key-locate"
before_after qubes-app-linux-split-gpg "unittest" python3 -m unittest \
    tests/unit/test_gpg_server_io.py tests/unit/test_wrapper_options.py
expect pass "gpg-server tests with AddressSanitizer and UBSan" in_dir "$TMP/wt/qubes-app-linux-split-gpg-after" \
    env CFLAGS="-fsanitize=address,undefined -fno-sanitize-recover=undefined" \
    LDFLAGS="-fsanitize=address,undefined" ASAN_OPTIONS=verify_asan_link_order=0:detect_leaks=0 \
    python3 -m unittest tests/unit/test_gpg_server_io.py
expect pass "make -C src (-Wall -Wextra -Werror)" in_dir "$TMP/wt/qubes-app-linux-split-gpg-after" \
    make -C src clean all
expect pass "bash -n gpg-client-wrapper" in_dir "$TMP/wt/qubes-app-linux-split-gpg-after" bash -n gpg-client-wrapper
# The VM packages list only test_evolution.py and test_thunderbird.py (see
# rpm_spec/gpg-split.spec.in and debian/qubes-gpg-split-tests.install), so
# "make -C tests install-vm" must not install the new unit tests.
# shellcheck disable=SC2016
expect pass "make -C tests install-vm installs only test_evolution.py and test_thunderbird.py" \
    in_dir "$TMP/wt/qubes-app-linux-split-gpg-after" bash -c '
        make -C tests install-vm DESTDIR="$1" > /dev/null &&
        [ "$(ls "$1/usr/lib/qubes-gpg-split" | tr "\n" " ")" = "test_evolution.py test_thunderbird.py " ]' \
    bash "$TMP/dest"
rm -rf "$TMP/dest"

section "qubes-app-linux-usb-proxy: usb-export and usb-reset"
before_after qubes-app-linux-usb-proxy "unittest" python3 -m unittest qubesusbproxy.test_scripts
expect pass "bash -n usb-export" in_dir "$TMP/wt/qubes-app-linux-usb-proxy-after" bash -n src/usb-export
expect pass "black -l80 --check test_scripts.py" in_dir "$TMP/wt/qubes-app-linux-usb-proxy-after" \
    black -l80 --check qubesusbproxy/test_scripts.py

section "qubes-app-linux-input-proxy: receiver allocation check, qubes-input-trigger"
before_after qubes-app-linux-input-proxy "unittest" python3 -m unittest qubesinputproxy.test_receiver
# The installed qubes-input-proxy package ships qubesinputproxy/test_receiver.py
# without src/ and qubes-rpc/, so both test classes must skip there.
mkdir "$TMP/installed"
cp -r "$TMP/wt/qubes-app-linux-input-proxy-after/qubesinputproxy" "$TMP/installed/"
# shellcheck disable=SC2016
expect pass "discover without the source tree skips both test classes" in_dir "$TMP/installed" \
    bash -c 'python3 -m unittest discover -v -p test_receiver.py 2>&1 | tee "$1" && grep -Fqx "OK (skipped=2)" "$1"' \
    bash "$TMP/installed.out"
rm -rf "$TMP/installed" "$TMP/installed.out"

section "qubes-core-agent-linux: qvm-template-repo-query, bind-dirs, qvm-actions"
before_after qubes-core-agent-linux "unittest" python3 -m unittest \
    qubesagent.test_qvm_template_repo_query qubesagent.test_bind_dirs qubesagent.test_qvm_actions
expect pass "spec file lists the new test modules" in_dir "$TMP/wt/qubes-core-agent-linux-after" \
    bash -c 'for m in test_qvm_template_repo_query test_bind_dirs test_qvm_actions; do
        grep -Fqx "%{python3_sitelib}/qubesagent/$m.py*" rpm_spec/core-agent.spec.in || exit 1; done'
# The base commit already has some shellcheck messages, so the output is shown
# but does not count.
in_dir "$TMP/wt/qubes-core-agent-linux-after" shellcheck -e SC1117 \
    qubes-rpc/qvm-template-repo-query vm-systemd/bind-dirs.sh qubes-rpc/qvm-actions.sh | grep -c '^In ' |
    sed 's/^/shellcheck messages after (4 on the base commit): /'

section "qubes-builderv2: container run, verify-file, tag message"
before_after qubes-builderv2 "pytest" "$PYTEST" -m pytest -q -p no:cacheprovider \
    tests/test_executors.py tests/test_scripts.py -k "podman_run or verify_file or tag_of_a_tag"
expect pass "black -l80 --check qubesbuilder" in_dir "$TMP/wt/qubes-builderv2-after" black -l80 --check qubesbuilder
expect pass "shellcheck verify-file" in_dir "$TMP/wt/qubes-builderv2-after" \
    shellcheck -x -e SC1117 qubesbuilder/plugins/fetch/scripts/verify-file

section "qubes-mgmt-salt: ssh-wrapper scp mode"
before_after qubes-mgmt-salt "unittest" python3 -m unittest tests/test_ssh_wrapper.py

section "leftovers"
leftovers="$(find "$TMP" -mindepth 1 -maxdepth 1 ! -name wt)"
if [ -z "$leftovers" ]; then echo "nothing left in TMPDIR besides the worktrees"; else
    echo "left in TMPDIR: $leftovers"
    MISMATCHES=$((MISMATCHES + 1))
fi

section "result"
if [ "$MISMATCHES" -eq 0 ]; then echo "all checks as expected"; else echo "$MISMATCHES check(s) not as expected"; fi
[ "$MISMATCHES" -eq 0 ]
