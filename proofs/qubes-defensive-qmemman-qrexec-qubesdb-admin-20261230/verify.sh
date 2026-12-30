#!/usr/bin/env bash
# Checks the patches in this directory.
#
# Every new test runs twice: against the original code, where it must fail,
# and against the patched code, where it must pass. The C harnesses are
# built with -Wall -Wextra -Werror and the address and undefined behaviour
# sanitizers. Sources come from GitHub unless REPOS points to a directory
# with local clones named like the repositories.
#
# Needs: git, gcc, make, python3 with pytest and the dependencies of the
# repositories under test, network access for the first run (clones and
# pytest-asyncio). The qrexec socket tests run as an unprivileged user, which
# is "nobody" when this script runs as root.
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
# unix socket paths are short, so the socket tests get their own short directory
SOCKDIR="$(mktemp -d /tmp/verify-sock.XXXXXX)"
chmod 755 "$WORK"
chmod 1777 "$SOCKDIR"
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_SYSTEM=/dev/null
failed=0

cleanup() {
    pkill -9 -f -- "$WORK/" 2>/dev/null
    for repo in "$WORK"/*/.git; do
        [ -e "$repo" ] || continue
        git -C "${repo%/.git}" worktree prune 2>/dev/null
    done
    rm -rf "$WORK" "$SOCKDIR"
}
trap cleanup EXIT

BASE_UTILS=fc2391371f38e23cd996822fb6950a18a0a311db
BASE_QREXEC=e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770
BASE_QUBESDB=f018c1646439f1c1ae9a655798e87d6211ca864f
BASE_ADMIN=8e45f31d198d5e70a991e77ab38395ea60424ada
BASE_VCHAN=e1da6dacf19056bfd4be4ecc43521bcba14e206d

section() { printf '\n######## %s\n' "$*"; }
log() { printf '%s\n' "$*"; }

clean() { sed -e "s|$WORK|<work>|g" -e "s|$SOCKDIR|<sockets>|g" -e "s|$DIR|<dir>|g" | LC_ALL=C tr -cd '\11\12\40-\176'; }

# usage: expect fail|pass DESCRIPTION COMMAND...
expect() {
    local want=$1 what=$2 rc
    shift 2
    log "\$ $what"
    "$@" 2>&1 | clean | tail -n "${TAIL:-8}"
    rc=${PIPESTATUS[0]}
    if [ "$want" = fail ] && [ "$rc" -ne 0 ]; then
        log "-> failed as expected (exit $rc)"
    elif [ "$want" = pass ] && [ "$rc" -eq 0 ]; then
        log "-> passed"
    else
        log "-> UNEXPECTED: wanted $want, exit $rc"
        failed=1
    fi
}

clone() {
    local name=$1 src=${2:-https://github.com/QubesOS/$1.git}
    if [ -n "${REPOS:-}" ] && [ -d "$REPOS/$name/.git" ]; then
        src="$REPOS/$name"
    fi
    [ -d "$WORK/$name" ] || git clone -q --no-checkout "$src" "$WORK/$name"
}

# usage: tree NAME LABEL BASE_SHA [PATCH...] -> $WORK/NAME-LABEL
tree() {
    local name=$1 label=$2 sha=$3
    shift 3
    clone "$name"
    git -C "$WORK/$name" worktree add -q --detach "$WORK/$name-$label" "$sha" || return 1
    if [ $# -gt 0 ]; then
        local patches=()
        for p in "$@"; do patches+=("$DIR/$p"); done
        git -C "$WORK/$name-$label" -c user.name=verify \
            -c user.email=verify@example.invalid am -q "${patches[@]}" || return 1
    fi
}

section "versions"
gcc --version | head -1
python3 --version
git --version

UTILS_PATCHES=(01-qubes-linux-utils-meminfo-writer-buffer-end.patch)
QREXEC_FIXES=(02-1-qubes-core-qrexec-process-io-drop-stdin-data.patch
              02-2-qubes-core-qrexec-agent-unregistered-connections.patch
              02-4-qubes-core-qrexec-policy-daemon-malformed-line.patch)
QREXEC_TESTS=(02-3-qubes-core-qrexec-agent-unregistered-connections-tests.patch
              02-5-qubes-core-qrexec-policy-daemon-malformed-line-tests.patch)
QREXEC_ALL=(02-1-qubes-core-qrexec-process-io-drop-stdin-data.patch
            02-2-qubes-core-qrexec-agent-unregistered-connections.patch
            02-3-qubes-core-qrexec-agent-unregistered-connections-tests.patch
            02-4-qubes-core-qrexec-policy-daemon-malformed-line.patch
            02-5-qubes-core-qrexec-policy-daemon-malformed-line-tests.patch)
QUBESDB_PATCHES=(03-qubes-core-qubesdb-client-watch-event-order.patch)
ADMIN_TESTS=(04-2-qubes-core-admin-firewall-expiry-timer-tests.patch
             04-4-qubes-core-admin-qmemman-save-mem-tests.patch
             04-6-qubes-core-admin-dispvm-discarded-preload-tests.patch)
ADMIN_ALL=(04-1-qubes-core-admin-firewall-expiry-timer.patch
           04-2-qubes-core-admin-firewall-expiry-timer-tests.patch
           04-3-qubes-core-admin-qmemman-save-mem.patch
           04-4-qubes-core-admin-qmemman-save-mem-tests.patch
           04-5-qubes-core-admin-dispvm-discarded-preload.patch
           04-6-qubes-core-admin-dispvm-discarded-preload-tests.patch)

CFLAGS_HARNESS="-std=gnu11 -g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all"

section "1. qubes-linux-utils: meminfo-writer parse()"
tree qubes-linux-utils base $BASE_UTILS || exit 1
tree qubes-linux-utils fix $BASE_UTILS "${UTILS_PATCHES[@]}" || exit 1
meminfo_harness() {
    gcc $CFLAGS_HARNESS -I "$DIR/harness/inc" -I "$WORK/qubes-linux-utils-$1/qmemman" \
        -o "$WORK/meminfo-$1" "$DIR/harness/test_meminfo_parse.c" && "$WORK/meminfo-$1"
}
expect fail "meminfo harness against the original meminfo-writer.c" meminfo_harness base
expect pass "meminfo harness against the patched meminfo-writer.c" meminfo_harness fix

section "2. qubes-core-qrexec: stdin buffer, agent slots, policy daemon"
tree qubes-core-qrexec base $BASE_QREXEC || exit 1
tree qubes-core-qrexec tests $BASE_QREXEC "${QREXEC_TESTS[@]}" || exit 1
tree qubes-core-qrexec fix $BASE_QREXEC "${QREXEC_ALL[@]}" || exit 1

LIBQREXEC_SOURCES="process_io.c remote.c write-stdin.c buffer.c ioall.c replace.c log.c txrx-vchan.c"
process_io_harness() {
    local src="$WORK/qubes-core-qrexec-$1/libqrexec" files=() f
    for f in $LIBQREXEC_SOURCES; do files+=("$src/$f"); done
    gcc $CFLAGS_HARNESS -D_GNU_SOURCE -D_POSIX_C_SOURCE=200809L -I "$DIR/harness/inc" \
        -I "$src" -o "$WORK/process-io-$1" "$DIR/harness/test_process_io_stdin_buf.c" \
        "${files[@]}" && "$WORK/process-io-$1"
}
expect fail "qrexec_process_io harness against the original libqrexec" process_io_harness base
expect pass "qrexec_process_io harness against the patched libqrexec" process_io_harness fix

# the socket tests need libvchan-socket
clone qubes-core-vchan-socket
git -C "$WORK/qubes-core-vchan-socket" worktree add -q --detach "$WORK/vchan-src" $BASE_VCHAN
VCHAN="$WORK/vchan"
mkdir -p "$VCHAN/lib/pkgconfig" "$VCHAN/include/vchan-socket"
# a newer gcc than the one this library was written for warns about an
# ignored write() result
CFLAGS=-Wno-error=unused-result make -s -C "$WORK/vchan-src/vchan" libvchan-socket.so >/dev/null 2>&1
cp "$WORK/vchan-src/vchan/libvchan-socket.so" "$VCHAN/lib/"
cp "$WORK/vchan-src/vchan/libvchan.h" "$VCHAN/include/vchan-socket/"
cat > "$VCHAN/lib/pkgconfig/vchan-socket.pc" <<EOF
Name: vchan-socket
Description: The vchan communication library (socket version)
Version: 4.1.0
Cflags: -I$VCHAN/include/vchan-socket
Libs: -L$VCHAN/lib -lvchan-socket -pthread
EOF

build_qrexec() {
    local dir="$WORK/qubes-core-qrexec-$1"
    (
        export PKG_CONFIG_PATH="$VCHAN/lib/pkgconfig" LDFLAGS="-Wl,-rpath,$VCHAN/lib"
        make -s -C "$dir/libqrexec" BACKEND_VMM=socket all &&
        make -s -C "$dir/agent" BACKEND_VMM=socket qrexec-agent qrexec-client-vm qrexec-fork-server &&
        make -s -C "$dir/daemon" BACKEND_VMM=socket all
    ) >"$WORK/build-$1.log" 2>&1 || { clean < "$WORK/build-$1.log" | tail -20; return 1; }
}
for label in base tests fix; do
    build_qrexec $label || { log "build of qrexec ($label) failed"; failed=1; }
done

# usage: unpriv COMMAND... : run as an unprivileged user, the agent tests start
# services through su and PAM when they run as root
unpriv() {
    local runner=()
    if [ "$(id -u)" -eq 0 ]; then
        runner=(runuser -u nobody --)
    fi
    "${runner[@]}" env -u PYTHONPYCACHEPREFIX TMPDIR="$SOCKDIR" HOME="$SOCKDIR" \
        PYTHONDONTWRITEBYTECODE=1 PYTEST_DISABLE_PLUGIN_AUTOLOAD=1 "$@"
}
agent_tests() {
    (cd "$WORK/qubes-core-qrexec-$1" && unpriv python3 -m pytest -o 'python_files=*.py' \
        -p no:cacheprovider -q qrexec/tests/socket/agent.py \
        -k "test_service_connect_invalid_socket or test_service_connect_no_free_slot or test_exec_no_free_slot")
}
expect fail "agent socket tests against the original qrexec-agent" agent_tests tests
expect pass "agent socket tests against the patched qrexec-agent" agent_tests fix

# regression check: whole socket test directory, as many tests fail on a host
# where /bin/sh is dash, compare the failing tests instead of expecting none
socket_failures() {
    (cd "$WORK/qubes-core-qrexec-$1" && unpriv python3 -m pytest -o 'python_files=*.py' \
        -p no:cacheprovider -q qrexec/tests/socket 2>&1 | grep -E '^FAILED' | sed 's/ - .*//' | sort)
}
socket_failures base > "$WORK/socket-failures-base.txt"
socket_failures fix > "$WORK/socket-failures-fix.txt"
log "\$ whole qrexec/tests/socket directory, original code: $(wc -l < "$WORK/socket-failures-base.txt") failing tests"
log "\$ whole qrexec/tests/socket directory, patched code: $(wc -l < "$WORK/socket-failures-fix.txt") failing tests"
sed 's/^/    /' "$WORK/socket-failures-base.txt"
if cmp -s "$WORK/socket-failures-base.txt" "$WORK/socket-failures-fix.txt"; then
    log "-> the same tests fail with and without the patches"
else
    log "-> UNEXPECTED: the failing tests differ"
    diff "$WORK/socket-failures-base.txt" "$WORK/socket-failures-fix.txt"
    failed=1
fi

# the policy daemon tests need pytest-asyncio
if python3 -c 'import pytest_asyncio' 2>/dev/null; then
    PYTEST_PYTHON=python3
else
    python3 -m venv --system-site-packages "$WORK/venv" && "$WORK/venv/bin/pip" install -q pytest-asyncio >/dev/null 2>&1
    PYTEST_PYTHON="$WORK/venv/bin/python"
fi
policy_tests() {
    (cd "$WORK/qubes-core-qrexec-$1" && env -u PYTHONPYCACHEPREFIX TMPDIR="$SOCKDIR" PYTHONDONTWRITEBYTECODE=1 \
        "$PYTEST_PYTHON" -m pytest -p no:cacheprovider -q qrexec/tests/tools/qrexec_policy_daemon.py)
}
TAIL=4 expect fail "policy daemon tests against the original qrexec_policy_daemon.py" policy_tests tests
TAIL=4 expect pass "policy daemon tests against the patched qrexec_policy_daemon.py" policy_tests fix
if command -v clang++ >/dev/null; then
    expect pass "the fuzz targets of qrexec build with the patched libqrexec" \
        make -s -C "$WORK/qubes-core-qrexec-fix/fuzz" qrexec_remote_fuzzer qrexec_daemon_fuzzer qubesrpc_parse_fuzzer
fi
expect pass "black -l80 on qrexec" bash -c "cd '$WORK/qubes-core-qrexec-fix' && black -l80 --check qrexec"
expect pass "pylint on the policy daemon" bash -c "cd '$WORK/qubes-core-qrexec-fix' && python3 -m pylint --rcfile=.pylintrc qrexec/tools/qrexec_policy_daemon.py"

section "3. qubes-core-qubesdb: order of watch events"
tree qubes-core-qubesdb base $BASE_QUBESDB || exit 1
tree qubes-core-qubesdb fix $BASE_QUBESDB "${QUBESDB_PATCHES[@]}" || exit 1
qubesdb_harness() {
    local src="$WORK/qubes-core-qubesdb-$1"
    gcc $CFLAGS_HARNESS -I "$src/include" -o "$WORK/qubesdb-$1" \
        "$DIR/harness/test_qdb_watch_order.c" "$src/client/qdb-client.c" && "$WORK/qubesdb-$1"
}
expect fail "watch order harness against the original qdb-client.c" qubesdb_harness base
expect pass "watch order harness against the patched qdb-client.c" qubesdb_harness fix

section "4. qubes-core-admin: firewall timer, qmemman, preloaded disposables"
tree qubes-core-admin tests $BASE_ADMIN "${ADMIN_TESTS[@]}" || exit 1
tree qubes-core-admin fix $BASE_ADMIN "${ADMIN_ALL[@]}" || exit 1
mkdir -p "$WORK/egg"
admin_tests() {
    local dir="$WORK/qubes-core-admin-$1"
    shift
    (
        cd "$dir" && python3 setup.py -q egg_info --egg-base "$WORK/egg" >/dev/null 2>&1
        env -u PYTHONPYCACHEPREFIX QUBES_TEST=1 PYTHONDONTWRITEBYTECODE=1 TMPDIR="$SOCKDIR" \
            PYTHONPATH="$dir/test-packages:$WORK/egg:$WORK/qubes-core-qrexec-base" \
            python3 -m pytest -p no:cacheprovider -q "$@"
    )
}
NEW_ADMIN_TESTS=(qubes/tests/firewall.py qubes/tests/vm/mix/net.py qubes/tests/qmemman.py qubes/tests/vm/dispvm.py
                 -k "test_008_save_replaces_expire_timer or test_175_remove_from_disk or TC_01_Qmemman_systemstate or discarded_while_created")
expect fail "new core-admin tests against the original code" admin_tests tests "${NEW_ADMIN_TESTS[@]}"
expect pass "new core-admin tests against the patched code" admin_tests fix "${NEW_ADMIN_TESTS[@]}"
expect pass "touched core-admin test modules, patched code" admin_tests fix \
    qubes/tests/firewall.py qubes/tests/vm/mix/net.py qubes/tests/qmemman.py \
    qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py
expect pass "black -l80 on qubes" bash -c "cd '$WORK/qubes-core-admin-fix' && black -l80 --check qubes"
expect pass "pylint on the changed core-admin modules" bash -c "cd '$WORK/qubes-core-admin-fix' && \
    PYTHONPATH='$WORK/qubes-core-admin-fix/test-packages:$WORK/qubes-core-qrexec-base' python3 -m pylint --rcfile=.pylintrc \
    qubes/firewall.py qubes/vm/mix/net.py qubes/qmemman/systemstate.py qubes/vm/dispvm.py"

section "5. patches replay on a clean base"
python3 - "$DIR/trees.json" "$WORK" <<'PY'
import json, subprocess, sys

trees = json.load(open(sys.argv[1]))
work = sys.argv[2]
labels = {
    "qubes-linux-utils": "fix",
    "qubes-core-qrexec": "fix",
    "qubes-core-qubesdb": "fix",
    "qubes-core-admin": "fix",
}
bad = 0
for name, info in trees.items():
    path = f"{work}/{name}-{labels[name]}"
    got = subprocess.check_output(
        ["git", "-C", path, "rev-parse", "HEAD^{tree}"], text=True
    ).strip()
    want = info["commits"][-1]["tree"]
    print(f"{name}: {len(info['commits'])} commits, tree {got}, recorded {want}")
    bad += got != want
sys.exit(1 if bad else 0)
PY
rc=$?
if [ $rc -ne 0 ]; then
    log "-> UNEXPECTED: a replayed tree differs from trees.json"
    failed=1
else
    log "-> every replayed tree equals the recorded one"
fi

section "6. qubes-core-admin-linux: not changed"
expect pass "a killed Pool worker leaves its task unfinished and Pool.join() blocked" \
    python3 "$DIR/evidence/pool_worker_killed.py"

section "result"
if [ "$failed" -eq 0 ]; then
    log "all checks behaved as expected"
else
    log "some checks did not behave as expected"
fi
exit "$failed"
