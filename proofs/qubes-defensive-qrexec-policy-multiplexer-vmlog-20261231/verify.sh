#!/bin/bash
# Applies the patches to fresh clones of the base commits and checks them.
#
#   QUBES_REPOS_DIR  directory with clones of qubes-core-qrexec,
#                    qubes-core-agent-linux, qubes-core-admin-linux and
#                    qubes-linux-utils
#   PYTHON           python3 with pytest and pytest-asyncio (default python3)
#
# Needs git, gcc, black, shellcheck and optionally pylint.
set -euo pipefail

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
PYTHON="${PYTHON:-python3}"
RUN="$(mktemp -d /tmp/verify-qrexec-rpc.XXXXXX)"
trap 'rm -rf -- "$RUN"' EXIT

REPOS=(qubes-core-qrexec qubes-core-agent-linux qubes-core-admin-linux)
GIT=(git -c user.name=verify -c user.email=verify@example.invalid
     -c commit.gpgsign=false -c core.hooksPath=/dev/null)

step() { printf '\n=== %s\n' "$*"; }
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# print the sorted names of failed tests from a pytest or unittest log
failed_tests() { sed -n -e 's/^FAILED \([^ ]*::[^ ]*\).*/\1/p' \
                        -e 's/^FAIL: \(.*\)/\1/p' "$1" | sort; }

expect_same() { # expect_same NAME ACTUAL-FILE EXPECTED-TEXT
    failed_tests "$2" >"$RUN/actual.txt"
    printf '%s\n' "$3" | sort >"$RUN/expected.txt"
    if ! diff "$RUN/actual.txt" "$RUN/expected.txt"; then
        fail "$1: the set of failing tests differs from the expected one"
    fi
}

step "tools"
"$PYTHON" -c 'import pytest, pytest_asyncio' ||
    fail "PYTHON needs pytest and pytest-asyncio"
for tool in git gcc black shellcheck; do
    command -v "$tool" >/dev/null || fail "missing $tool"
done
black --version
shellcheck --version | sed -n 2p
gcc --version | head -n 1
"$PYTHON" --version

step "apply the patches on clean clones of the base commits"
mkdir "$RUN/base" "$RUN/fixed"
for repo in "${REPOS[@]}"; do
    base="$("$PYTHON" -c '
import json, sys
for r in json.load(open(sys.argv[1]))["repositories"]:
    if r["repo"] == sys.argv[2]:
        print(r["base"])' "$OUT/trees.json" "$repo")"
    tree="$("$PYTHON" -c '
import json, sys
for r in json.load(open(sys.argv[1]))["repositories"]:
    if r["repo"] == sys.argv[2]:
        print(r["tree"])' "$OUT/trees.json" "$repo")"
    for kind in base fixed; do
        git clone -q "$REPOS_DIR/$repo" "$RUN/$kind/$repo"
        "${GIT[@]}" -C "$RUN/$kind/$repo" checkout -q "$base"
    done
    "${GIT[@]}" -C "$RUN/fixed/$repo" am -q "$OUT/patches/$repo"/*.patch
    got="$(git -C "$RUN/fixed/$repo" rev-parse 'HEAD^{tree}')"
    [ "$got" = "$tree" ] || fail "$repo: tree $got, expected $tree"
    printf '%s: %s patches applied, tree %s\n' "$repo" \
        "$(ls "$OUT/patches/$repo" | wc -l)" "$got"
    git -C "$RUN/fixed/$repo" log --format='  %h %an <%ae> %s' "$base"..HEAD
    if git -C "$RUN/fixed/$repo" log --format=%B "$base"..HEAD |
            grep -qi '^Co-authored-by:'; then
        fail "$repo: Co-authored-by trailer found"
    fi
done

step "qubes-core-qrexec: black"
cd "$RUN/fixed/qubes-core-qrexec"
black -l80 --check qrexec

QREXEC_SUITE=(qrexec/tests/policy qrexec/tests/tools qrexec/tests/server.py
              qrexec/tests/multiplexer.py)
pytest_run() { # pytest_run LOG
    "$PYTHON" -m pytest -q -W ignore --tb=short -rf -o 'python_files=*.py' \
        "${QREXEC_SUITE[@]}" >"$1" 2>&1 || return 1
}

step "qubes-core-qrexec: suite on the base commit (regression baseline)"
(cd "$RUN/base/qubes-core-qrexec" &&
    "$PYTHON" -m pytest -q -W ignore --tb=short -rf -o 'python_files=*.py' \
        qrexec/tests/policy qrexec/tests/tools qrexec/tests/server.py \
        >"$RUN/qrexec-base.log" 2>&1) || { tail -n 20 "$RUN/qrexec-base.log"; fail "base suite"; }
tail -n 1 "$RUN/qrexec-base.log"

step "qubes-core-qrexec: suite with the patches"
pytest_run "$RUN/qrexec-fixed.log" || { tail -n 30 "$RUN/qrexec-fixed.log"; fail "patched suite"; }
tail -n 1 "$RUN/qrexec-fixed.log"

step "qubes-core-qrexec: new tests with the fixes reverted must fail"
base="$(git -C "$RUN/base/qubes-core-qrexec" rev-parse HEAD)"
mapfile -t fixfiles <<<"$(git diff --name-only "$base" HEAD -- . \
    ':!qrexec/tests' ':!rpm_spec')"
printf 'reverted: %s\n' "${fixfiles[@]}"
git checkout -q "$base" -- "${fixfiles[@]}"
if pytest_run "$RUN/qrexec-reverted.log"; then
    fail "tests pass without the fixes"
fi
grep -E '^FAILED|passed|failed' "$RUN/qrexec-reverted.log" | cut -c1-150
expect_same qrexec "$RUN/qrexec-reverted.log" \
'qrexec/tests/multiplexer.py::TC_00_Multiplexer::test_000_fifos_in_private_directory
qrexec/tests/policy/admin.py::test_api_replace_circular_include
qrexec/tests/policy/admin.py::test_register_argument_keyword_target
qrexec/tests/policy/admin.py::test_register_argument_no_trailing_newline
qrexec/tests/policy/parser.py::TC_20_Policy::test_004_include_circular
qrexec/tests/policy/parser.py::TC_20_Policy::test_005_include_service_circular
qrexec/tests/server.py::test_server_replaces_dangling_symlink
qrexec/tests/tools/qrexec_policy_daemon.py::TestPolicyDaemon::test_qrexec_request_target_with_colon[@dispvm:default-dvm]
qrexec/tests/tools/qrexec_policy_daemon.py::TestPolicyDaemon::test_qrexec_request_target_with_colon[uuid:33e31fb2-31a3-4486-abef-e141416221d9]
qrexec/tests/tools/qrexec_policy_exec.py::test_023_deny_source_not_in_system_info
qrexec/tests/tools/qrexec_policy_exec.py::test_035_path_option'
git reset -q --hard HEAD
pytest_run "$RUN/qrexec-fixed2.log" || fail "suite after restoring the fixes"
tail -n 1 "$RUN/qrexec-fixed2.log"

step "qubes-core-qrexec: shell scripts"
for f in lib/qubes-rpc-multiplexer qubes-rpc-base/qubes.WaitForSession \
         qubes-rpc-dom0/policy.RegisterArgument; do
    case "$(head -n 1 "$f")" in
        *python*) "$PYTHON" -m py_compile "$f"; rm -rf "$(dirname "$f")/__pycache__" ;;
        *) sh -n "$f" ;;
    esac
done
for f in lib/qubes-rpc-multiplexer qubes-rpc-base/qubes.WaitForSession; do
    before="$(cd "$RUN/base/qubes-core-qrexec" && shellcheck -e SC1117 "$f" | grep -c '^In ' || true)"
    after="$(shellcheck -e SC1117 "$f" | grep -c '^In ' || true)"
    printf 'shellcheck %s: %s findings before, %s after\n' "$f" "$before" "$after"
    [ "$after" -le "$before" ] || fail "new shellcheck findings in $f"
done

if command -v pylint >/dev/null; then
    step "qubes-core-qrexec: pylint on the changed modules"
    changed=(qrexec/policy/parser.py qrexec/server.py qrexec/utils.py
             qrexec/tools/qrexec_policy_daemon.py
             qrexec/tools/qrexec_policy_exec.py)
    pl() { pylint --score=n "${changed[@]}" 2>&1 | grep -cE '^qrexec/.*: [CRWEF][0-9]+' || true; }
    after="$(pl)"
    before="$(cd "$RUN/base/qubes-core-qrexec" && pl)"
    printf 'pylint messages: %s before, %s after\n' "$before" "$after"
    [ "$after" -le "$before" ] || fail "new pylint messages"
fi

step "qubes-core-agent-linux: build vm-log with ASan and UBSan, run the tests"
UTILS="$REPOS_DIR/qubes-linux-utils/qrexec-lib"
[ -r "$UTILS/pure.h" ] || fail "qubes-linux-utils/qrexec-lib/pure.h not found"
mkdir "$RUN/stub" "$RUN/stub/qubes"
cat >"$RUN/stub/qubesdb-client.h" <<'EOF'
#include <stdlib.h>
#include <string.h>
typedef void *qdb_handle_t;
static inline qdb_handle_t qdb_open(const char *p) { (void)p; return (void *)1; }
static inline void qdb_close(qdb_handle_t h) { (void)h; }
static inline char *qdb_read(qdb_handle_t h, const char *p, unsigned int *l)
{ (void)h; (void)p; (void)l; return strdup("stderr"); }
EOF
ln -s "$UTILS/pure.h" "$RUN/stub/qubes/pure.h"
build_vm_log() { # build_vm_log CHECKOUT
    gcc -g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined \
        -fno-sanitize-recover=undefined -I"$RUN/stub" -I"$UTILS" \
        "$1/qubes-rpc/vm-log.c" "$UTILS/unicode.c" "$UTILS/qube-name.c" \
        -o "$1/qubes-rpc/vm-log"
}
cd "$RUN/fixed/qubes-core-agent-linux"
build_vm_log "$PWD"
unittest_run() { "$PYTHON" -m unittest qubesagent.test_tools -v >"$1" 2>&1; }
unittest_run "$RUN/agent-fixed.log" || { tail -n 30 "$RUN/agent-fixed.log"; fail "agent tests"; }
grep -E 'ok$|skipped|^Ran|^OK' "$RUN/agent-fixed.log" | cut -c1-150

step "qubes-core-agent-linux: new tests with the fixes reverted must fail"
base="$(git -C "$RUN/base/qubes-core-agent-linux" rev-parse HEAD)"
mapfile -t fixfiles <<<"$(git diff --name-only "$base" HEAD -- . ':!qubesagent')"
printf 'reverted: %s\n' "${fixfiles[@]}"
git checkout -q "$base" -- "${fixfiles[@]}"
gcc -g -O1 -Wall -Wextra -I"$RUN/stub" -I"$UTILS" qubes-rpc/vm-log.c \
    "$UTILS/unicode.c" "$UTILS/qube-name.c" -o qubes-rpc/vm-log
if unittest_run "$RUN/agent-reverted.log"; then fail "tests pass without the fixes"; fi
grep -E '^FAIL:|^FAILED|^Ran' "$RUN/agent-reverted.log"
expect_same agent "$RUN/agent-reverted.log" \
'test_00_confirm_every_line (qubesagent.test_tools.TestVmLog.test_00_confirm_every_line)
test_10_nul_in_long_line (qubesagent.test_tools.TestVmLog.test_10_nul_in_long_line)
test_00_keep_whitespace (qubesagent.test_tools.TestRegisterBackupLocation.test_00_keep_whitespace)'
git reset -q --hard HEAD
build_vm_log "$PWD"
unittest_run "$RUN/agent-fixed2.log" || fail "tests after restoring the fixes"
grep -E '^Ran|^OK' "$RUN/agent-fixed2.log"

step "qubes-core-agent-linux: shell scripts"
for f in qubes-rpc/qubes.RestoreById qubes-rpc/qubes.RegisterBackupLocation \
         qubes-rpc/qvm-template-repo-query qubes-rpc/qvm-copy-to-vm.gnome; do
    case "$(head -n 1 "$f")" in
        *bash*) bash -n "$f" ;;
        *) sh -n "$f" ;;
    esac
    before="$(cd "$RUN/base/qubes-core-agent-linux" && shellcheck -e SC1117 "$f" | grep -c '^In ' || true)"
    after="$(shellcheck -e SC1117 "$f" | grep -c '^In ' || true)"
    printf 'shellcheck %s: %s findings before, %s after\n' "$f" "$before" "$after"
    [ "$after" -le "$before" ] || fail "new shellcheck findings in $f"
done

step "qubes-core-admin-linux: syntax"
(cd "$RUN/fixed/qubes-core-admin-linux" &&
    "$PYTHON" -m py_compile qubes-rpc/qubes.repos.Enable &&
    rm -rf qubes-rpc/__pycache__)

step "behaviour checks of the services without a test fixture"
export QREXEC_DIR="$RUN/fixed/qubes-core-qrexec"
export AGENT_DIR="$RUN/fixed/qubes-core-agent-linux"
export ADMIN_LINUX_DIR="$RUN/fixed/qubes-core-admin-linux"
"$PYTHON" "$OUT/harnesses/harness_shell_services.py" >"$RUN/harness-fixed.log" 2>&1 ||
    { cat "$RUN/harness-fixed.log"; fail "harness on the patched checkouts"; }
grep -E ' \.\.\. |^Ran|^OK' "$RUN/harness-fixed.log" | sed 's/ (__main__\.[^)]*)//'

step "the same checks on the base commits must fail"
export QREXEC_DIR="$RUN/base/qubes-core-qrexec"
export AGENT_DIR="$RUN/base/qubes-core-agent-linux"
export ADMIN_LINUX_DIR="$RUN/base/qubes-core-admin-linux"
if "$PYTHON" "$OUT/harnesses/harness_shell_services.py" >"$RUN/harness-base.log" 2>&1; then
    fail "harness passes on the base commits"
fi
grep -E '^FAIL:|^Ran|^FAILED' "$RUN/harness-base.log" | sed 's/ (__main__\.[^)]*)//'
expect_same harness "$RUN/harness-base.log" \
'test_double_dash_before_file_names (__main__.TestCopyToVmGnome.test_double_dash_before_file_names)
test_no_argument (__main__.TestReposEnable.test_no_argument)
test_unknown_repository (__main__.TestReposEnable.test_unknown_repository)
test_early_epipe_keeps_status_and_removes_fifo_directory (__main__.TestRestoreById.test_early_epipe_keeps_status_and_removes_fifo_directory)
test_location_with_surrounding_spaces_is_kept (__main__.TestRestoreById.test_location_with_surrounding_spaces_is_kept)
test_urls_are_not_globbed (__main__.TestTemplateRepoQuery.test_urls_are_not_globbed)
test_root_failed_session_lists_failed_units_and_fails (__main__.TestWaitForSession.test_root_failed_session_lists_failed_units_and_fails)
test_root_waits_for_gui_user_session (__main__.TestWaitForSession.test_root_waits_for_gui_user_session)'

step "ALL CHECKS PASSED"
