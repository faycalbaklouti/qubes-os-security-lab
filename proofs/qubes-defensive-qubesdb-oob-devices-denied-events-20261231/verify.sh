#!/bin/bash
# Rebuilds the patched trees from the exported patches, checks that they match
# trees.json, and runs every test before and after the fixes.
# Usage: QUBES_REPOS_DIR=/path/to/repos verify.sh (from any directory).
# Needs python3, gcc, git, pytest and clean checkouts of qubes-core-qubesdb,
# qubes-core-admin and qubes-core-qrexec under $QUBES_REPOS_DIR.
set -u
OUT=$(cd "$(dirname "$0")" && pwd)
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
QREXEC=$REPOS_DIR/qubes-core-qrexec
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-qdb-admin.XXXXXX)"
export GIT_COMMITTER_NAME=verify GIT_COMMITTER_EMAIL=verify@example.invalid
FAILED=0

say() { printf '\n=== %s ===\n' "$*"; }
expect_pass() { "$@" || { echo "UNEXPECTED FAILURE: $*"; FAILED=1; }; }
expect_fail() { if "$@"; then echo "UNEXPECTED PASS: $*"; FAILED=1; else echo "failed as expected"; fi; }
tree_of() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["repos"][sys.argv[2]]["head_tree"])' "$OUT/trees.json" "$1"; }
base_of() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["repos"][sys.argv[2]]["base"])' "$OUT/trees.json" "$1"; }

clone_at() { # repo dir
    git clone -q "$REPOS_DIR/$1" "$2" && git -C "$2" checkout -q --detach "$(base_of "$1")"
}

rebuild() { # repo
    local repo=$1 dir=$RUN/$1
    clone_at "$repo" "$dir" || return 1
    git -C "$dir" -c user.name=verify -c user.email=verify@example.invalid am -q "$OUT"/patches/"$repo"/*.patch || return 1
    local got; got=$(git -C "$dir" rev-parse 'HEAD^{tree}')
    if [ "$got" = "$(tree_of "$repo")" ]; then echo "$repo: tree $got matches trees.json"; else echo "$repo: TREE MISMATCH $got"; FAILED=1; fi
}

say "versions"
python3 --version; gcc --version | head -1; git --version

say "rebuild patched trees from patches"
rebuild qubes-core-qubesdb
rebuild qubes-core-admin
BASEDB=$RUN/qubesdb-base
clone_at qubes-core-qubesdb "$BASEDB"

say "qubesdb daemon sockets, base (a partial request blocks the daemon)"
expect_fail env QDB_REPO="$BASEDB" timeout 300 python3 "$OUT/harnesses/qubesdb/test_daemon_sockets.py"
say "qubesdb daemon sockets, patched"
expect_pass env QDB_REPO="$RUN/qubes-core-qubesdb" timeout 300 python3 "$OUT/harnesses/qubesdb/test_daemon_sockets.py"
say "qubesdb daemon sockets, patched, with ASan and UBSan"
expect_pass env QDB_REPO="$RUN/qubes-core-qubesdb" timeout 300 python3 "$OUT/harnesses/qubesdb/test_daemon_sockets.py" --sanitize

say "qubesdb client tests (empty path, closed handle, watch EOF), base"
expect_fail env QDB_REPO="$BASEDB" timeout 300 python3 "$OUT/harnesses/qubesdb/run_client_tests.py"
say "qubesdb client tests, patched"
expect_pass env QDB_REPO="$RUN/qubes-core-qubesdb" timeout 300 python3 "$OUT/harnesses/qubesdb/run_client_tests.py"

say "core-admin test environment"
mkdir -p "$RUN/egg"
(cd "$RUN/qubes-core-admin" && QUBES_TEST=1 python3 setup.py -q egg_info --egg-base "$RUN/egg") >/dev/null 2>&1
PYT="$RUN/egg:$QREXEC"
NEW='test_010_device_attach_denied_interface or test_011_device_attach_allowed_interface or test_014_vetoed_assign or test_020_events_domain_delete'

say "core-admin: base plus the tests only (the new tests must fail)"
TESTONLY=$RUN/admin-testonly
clone_at qubes-core-admin "$TESTONLY"
git -C "$TESTONLY" -c user.name=verify -c user.email=verify@example.invalid am -q \
    "$OUT"/patches/qubes-core-admin/0002-*.patch "$OUT"/patches/qubes-core-admin/0004-*.patch "$OUT"/patches/qubes-core-admin/0006-*.patch
(cd "$TESTONLY" && PYTHONPATH="$TESTONLY:$PYT" expect_fail python3 -m pytest -q -p no:cacheprovider qubes/tests/ext_admin.py qubes/tests/devices.py -k "$NEW")
(cd "$TESTONLY" && PYTHONPATH="$TESTONLY:$PYT" python3 -m pytest -q -p no:cacheprovider qubes/tests/ext_admin.py qubes/tests/devices.py -k "$NEW" 2>&1 | grep -E '^(FAILED|[0-9]+ (failed|passed))')

say "core-admin: patched, new tests"
(cd "$RUN/qubes-core-admin" && PYTHONPATH="$RUN/qubes-core-admin:$PYT" expect_pass python3 -m pytest -q -p no:cacheprovider qubes/tests/ext_admin.py qubes/tests/devices.py -k "$NEW")
say "core-admin: patched, related suites"
(cd "$RUN/qubes-core-admin" && PYTHONPATH="$RUN/qubes-core-admin:$PYT" expect_pass python3 -m pytest -q -p no:cacheprovider qubes/tests/ext_admin.py qubes/tests/devices.py qubes/tests/api_internal.py qubes/tests/events.py)
say "core-admin: patched, api_admin (test_notes_set fails on the base too)"
(cd "$RUN/qubes-core-admin" && PYTHONPATH="$RUN/qubes-core-admin:$PYT" expect_pass python3 -m pytest -q -p no:cacheprovider qubes/tests/api_admin.py --deselect qubes/tests/api_admin.py::TC_00_VMs::test_notes_set)

say "cleanup"
rm -rf "$RUN"

say "result"
if [ $FAILED = 0 ]; then echo "VERIFY OK"; else echo "VERIFY FAILED"; fi
exit $FAILED
