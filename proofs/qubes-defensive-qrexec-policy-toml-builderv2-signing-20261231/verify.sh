#!/bin/bash
# Checks the patch bundle: applies the patches to pristine checkouts and runs
# each test on the base tree (must fail) and on the patched tree (must pass).
#
# Usage: QUBES_REPOS_DIR=/path/with/the/repositories ./verify.sh
# QUBES_REPOS_DIR holds qubes-core-qrexec, qubes-builderv2 and
# qubes-core-vchan-socket checkouts. Needs git, gcc, clang, make, pkg-config,
# python3 with pytest, black and shellcheck. Nothing outside a scratch
# directory below /tmp is written.
set -u

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-qrexec-bv2.XXXXXX)"
trap 'rm -rf -- "$RUN"' EXIT

export HOME="$RUN/home"
mkdir -p "$HOME"
export GIT_AUTHOR_NAME=verify GIT_AUTHOR_EMAIL=verify@example.invalid
export GIT_COMMITTER_NAME=verify GIT_COMMITTER_EMAIL=verify@example.invalid
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export QUBES_BUILDER_NO_UPDATE_CHECK=1

QREXEC_BASE=e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770
BUILDER_BASE=2dfa6e104f91eceb8e46bd37ed4d2a80be593f03

failures=0

# Print only ASCII, so that tool output with emoji or accents stays readable.
ascii() { LC_ALL=C tr -cd '\11\12\40-\176'; }

section() { printf '\n=== %s\n' "$1"; }

# expect_status WANT LABEL COMMAND...: run the command, compare its exit status
# with WANT ("zero" or "nonzero").
expect_status() {
    local want="$1" label="$2" rc
    shift 2
    "$@" 2>&1 | ascii | tail -n 30
    rc=${PIPESTATUS[0]}
    if { [ "$want" = zero ] && [ "$rc" -eq 0 ]; } ||
       { [ "$want" = nonzero ] && [ "$rc" -ne 0 ]; }; then
        printf 'OK   %s (exit status %s)\n' "$label" "$rc"
    else
        printf 'FAIL %s (exit status %s, wanted %s)\n' "$label" "$rc" "$want"
        failures=$((failures + 1))
    fi
}

# make_tree NAME REPO BASE [only-tests]: clone REPO at BASE into $RUN/NAME and
# apply the bundle's patches (or only the tests patches).
make_tree() {
    local name="$1" repo="$2" base="$3" mode="${4:-all}" patch
    git clone -q --no-hardlinks "$REPOS_DIR/$repo" "$RUN/$name" || return 1
    git -C "$RUN/$name" checkout -q --detach "$base" || return 1
    [ "$mode" = none ] && return 0
    for patch in "$OUT/patches/$repo"/*.patch; do
        if [ "$mode" = tests ]; then
            case "$(basename "$patch")" in *-tests-*) ;; *) continue ;; esac
        fi
        git -C "$RUN/$name" am -q --no-gpg-sign "$patch" || return 1
    done
}

section "Trees"
make_tree qrexec-base qubes-core-qrexec "$QREXEC_BASE" none
make_tree qrexec-tests qubes-core-qrexec "$QREXEC_BASE" tests
make_tree qrexec-fixed qubes-core-qrexec "$QREXEC_BASE" all
make_tree builder-tests qubes-builderv2 "$BUILDER_BASE" tests
make_tree builder-fixed qubes-builderv2 "$BUILDER_BASE" all
for tree in qrexec-fixed builder-fixed; do
    repo=qubes-core-qrexec
    [ "$tree" = builder-fixed ] && repo=qubes-builderv2
    got="$(git -C "$RUN/$tree" rev-parse 'HEAD^{tree}')"
    want="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]]["head_tree"])' "$OUT/trees.json" "$repo")"
    if [ "$got" = "$want" ]; then
        printf 'OK   %s tree %s matches trees.json\n' "$repo" "$got"
    else
        printf 'FAIL %s tree %s differs from trees.json (%s)\n' "$repo" "$got" "$want"
        failures=$((failures + 1))
    fi
done

section "qubes-core-qrexec: Python tests (policy and tools)"
qrexec_pytest() {
    local rc
    (cd "$RUN/$1" && SKIP_SOCKET_TESTS=1 python3 -m pytest -o 'python_files=*.py' \
        -q -p no:cacheprovider qrexec/tests/policy qrexec/tests/tools \
        --ignore=qrexec/tests/tools/qrexec_policy_daemon.py \
        >"$RUN/$1.pytest.log" 2>&1)
    rc=$?
    grep -E '^(FAILED|ERROR)|passed|failed' "$RUN/$1.pytest.log"
    return $rc
}
expect_status nonzero "base plus new tests fails" qrexec_pytest qrexec-tests
expect_status zero "patched tree passes" qrexec_pytest qrexec-fixed

section "qubes-core-qrexec: black on the patched tree"
expect_status zero "black -l80 --check qrexec" \
    sh -c "cd '$RUN/qrexec-fixed' && black -l80 --check qrexec"

section "qubes-core-qrexec: libqrexec and agent with the socket backend"
# libvchan-socket is built in a scratch prefix. Its Makefile uses -Werror, and
# a newer glibc rejects an ignored write() result, so that one warning is
# allowed here. qrexec itself is built with its own -Werror flags.
build_vchan() {
    cp -a "$REPOS_DIR/qubes-core-vchan-socket" "$RUN/vchan-socket" &&
    (cd "$RUN/vchan-socket" &&
        CFLAGS=-Wno-error=unused-result make all &&
        make install DESTDIR="$RUN/vchan-root" PREFIX=/usr LIBDIR=/usr/lib) &&
    sed -i "s#^prefix=.*#prefix=$RUN/vchan-root/usr#; \
s#^includedir=.*#includedir=$RUN/vchan-root/usr/include#; \
s#^libdir=.*#libdir=$RUN/vchan-root/usr/lib#" \
        "$RUN"/vchan-root/usr/lib/pkgconfig/*.pc
}
expect_status zero "build libvchan-socket" sh -c "$(declare -f build_vchan); \
REPOS_DIR='$REPOS_DIR' RUN='$RUN' build_vchan >/dev/null 2>&1"

export PKG_CONFIG_PATH="$RUN/vchan-root/usr/lib/pkgconfig"
export LIBRARY_PATH="$RUN/vchan-root/usr/lib"
export LD_LIBRARY_PATH="$RUN/vchan-root/usr/lib"

build_qrexec() {
    # Same flags as USE_ASAN=1 ./run-tests of qubes-core-qrexec.
    (cd "$RUN/$1" &&
        export CC=clang CFLAGS='-fsanitize=address,undefined' \
            LDFLAGS='-fsanitize=address,undefined' &&
        make -C libqrexec BACKEND_VMM=socket clean all &&
        make -C agent BACKEND_VMM=socket clean qrexec-client-vm qrexec-agent) \
        >"$RUN/$1.build.log" 2>&1
}
expect_status zero "build base with -Werror and sanitizers" build_qrexec qrexec-base
expect_status zero "build patched tree with -Werror and sanitizers" build_qrexec qrexec-fixed

run_harness() {
    local tree="$1" objs o cf
    objs=""
    for o in unix-server ioall buffer exec txrx-vchan write-stdin replace \
        remote process_io log toml open_logger vchan_timeout; do
        objs="$objs libqrexec/$o.o"
    done
    cf="-std=gnu11 -g -Wall -Wextra -Werror -D_GNU_SOURCE -fsanitize=address,undefined \
-Ilibqrexec -Iagent -I$RUN/vchan-root/usr/include/vchan-socket"
    mkdir -p "$RUN/$tree.harness/scratch"
    cd "$RUN/$tree" || return 2
    # shellcheck disable=SC2086
    clang $cf "$OUT/harnesses/libqrexec_config_harness.c" $objs \
        -o "$RUN/$tree.harness/config" -lvchan-socket -lpthread || return 2
    # shellcheck disable=SC2086
    clang $cf -ftrivial-auto-var-init=pattern "$OUT/harnesses/client_vm_sun_path_harness.c" \
        "$OUT/harnesses/connect_stub.c" agent/qrexec-agent-data.o $objs \
        -o "$RUN/$tree.harness/sun_path" -lvchan-socket -lpthread || return 2
    # LeakSanitizer stays on: a failed load must not leak the user name.
    export ASAN_OPTIONS=detect_leaks=1
    local rc=0 log="$RUN/$tree.harness/output.log"
    "$RUN/$tree.harness/config" "$RUN/$tree.harness/scratch" >"$log" 2>&1 || rc=1
    "$RUN/$tree.harness/sun_path" >>"$log" 2>&1 || rc=1
    grep -E '^(PASS|FAIL): |ERROR: (Address|Leak)Sanitizer|^SUMMARY: ' "$log"
    return $rc
}
expect_status nonzero "C harnesses fail on the base tree" run_harness qrexec-base
expect_status zero "C harnesses pass on the patched tree" run_harness qrexec-fixed

section "qubes-builderv2: tests"
builder_selected() {
    local rc
    (cd "$RUN/$1" && python3 -m pytest -q -p no:cacheprovider \
        tests/test_plugins.py \
        tests/test_executors.py::test_ssh_windows_copy_in_scp_error \
        tests/test_executors.py::test_ssh_windows_copy_out_scp_error \
        tests/test_executors.py::test_ssh_windows_upload_scp_error \
        tests/test_executors.py::test_ssh_windows_cmd_stops_at_first_error \
        tests/test_scripts.py::test_update_rpmbuildinfo \
        tests/test_scripts.py::test_update_rpmbuildinfo_missing_package \
        tests/test_cli_cleanup.py::test_cleanup_chroot_only_unused \
        tests/test_cli_cleanup.py::test_cleanup_chroot_only_unused_no_chroot_cache \
        >"$RUN/$1.pytest.log" 2>&1)
    rc=$?
    grep -E '^(FAILED|ERROR)|passed|failed' "$RUN/$1.pytest.log"
    return $rc
}
expect_status nonzero "base plus new tests fails" builder_selected builder-tests
expect_status zero "patched tree passes" builder_selected builder-fixed

section "qubes-builderv2: black and shellcheck on the patched tree"
expect_status zero "black -l80 --check qubesbuilder" \
    sh -c "cd '$RUN/builder-fixed' && black -l80 --check qubesbuilder"
expect_status zero "shellcheck update-rpmbuildinfo" \
    sh -c "cd '$RUN/builder-fixed' && shellcheck -x -e SC1117 qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo"

section "Result"
if [ "$failures" -eq 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$failures CHECK(S) FAILED"
fi
[ "$failures" -eq 0 ]
