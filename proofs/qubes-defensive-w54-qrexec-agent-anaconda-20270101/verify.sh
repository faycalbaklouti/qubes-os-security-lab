#!/usr/bin/env bash
# Replays the patches on the pinned base commits and runs every check before
# (expected to fail) and after (expected to pass) the fix commits.
#   BASES=<dir with clones of the three repos> bash verify.sh > verification.log 2>&1
# Optional: PYTHON (python3 with pytest, psutil, black), TINYPROXY (binary),
# VCHAN_PREFIX (install root of qubes-core-vchan-socket, built when unset),
# ANACONDA_TARBALL (anaconda-41.35.tar.bz2, downloaded when unset).
# Needs: git gcc clang make pkg-config unshare ip mount patch python3 curl
# sha512sum grep.
# Nothing leaves the machine except the two downloads above; the proxy test
# runs in private network and mount namespaces (unshare -mn, as root).
set -u -o pipefail
OUT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
BASES=${BASES:?set BASES to the directory holding the repository clones}
PYTHON=${PYTHON:-python3}
TINYPROXY=${TINYPROXY:-tinyproxy}
WORK=$(mktemp -d "${TMPDIR:-/tmp}/verify-XXXXXX")
FAILS=0
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_COMMITTER_NAME=faycalbaklouti
export GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com

BASE_anaconda=388f85b; BASE_qrexec=e0e9458; BASE_agent=b7b8208

say() { printf '\n===== %s\n' "$*"; }
# expect <fail|pass> <label> <command...>: run, report whether it behaved as expected.
# A check expected to fail must exit nonzero and print the line that names the
# bug (the extended regular expression in FAIL_RE, required for "fail"), so a
# build error or a crash of the check itself is not taken for the baseline.
# Output that matches REJECT_RE (optional) turns an expected failure into a
# FAIL, for example a matcher error that also makes the test fail.
expect() {
    local want=$1 label=$2; shift 2
    "$@" > "$WORK/last.out" 2>&1; local rc=$?
    sed 's/^/    | /' "$WORK/last.out" | tail -n "${TAIL:-12}"
    if [ "$want" = fail ] && [ -z "${FAIL_RE:-}" ]; then
        echo "FAIL: $label (no FAIL_RE given for a check expected to fail)"; FAILS=$((FAILS + 1))
    elif [ "$want" = fail ] && [ $rc -ne 0 ] && grep -Eq -- "$FAIL_RE" "$WORK/last.out" &&
         { [ -z "${REJECT_RE:-}" ] || ! grep -Eq -- "$REJECT_RE" "$WORK/last.out"; }; then
        echo "PASS: $label (exit $rc, failed as intended: $FAIL_RE)"
    elif [ "$want" = pass ] && [ $rc -eq 0 ]; then
        echo "PASS: $label (exit $rc, expected to $want)"
    else
        echo "FAIL: $label (exit $rc, expected to $want${FAIL_RE:+ with: $FAIL_RE}${REJECT_RE:+ and without: $REJECT_RE})"; FAILS=$((FAILS + 1))
    fi
}

clone() { # name baserev patchdir -> $WORK/name with the patches applied
    git clone -q "$BASES/$1" "$WORK/$1" && git -C "$WORK/$1" checkout -q "$2" &&
    git -C "$WORK/$1" -c user.name=faycalbaklouti -c user.email="$GIT_COMMITTER_EMAIL" \
        am -q "$OUT"/patches/"$1"/*.patch
}
die() { echo "setup error: $*"; exit 2; }
snapshot() { # repo rev dest
    mkdir -p "$3" && git -C "$WORK/$1" archive "$2" | tar x -C "$3" || die "cannot snapshot $1 $2"
}

say "environment"
git --version; gcc --version | head -1; clang --version | head -1
"$PYTHON" --version; "$TINYPROXY" -v 2>&1 | head -1; uname -sr

for r in qubes-core-qrexec:$BASE_qrexec qubes-anaconda:$BASE_anaconda qubes-core-agent-linux:$BASE_agent; do
    clone "${r%%:*}" "${r##*:}" || { echo "setup error: cannot apply patches of ${r%%:*}"; exit 2; }
done

say "authorship of the commits (no Co-authored-by)"
git -C "$WORK/qubes-core-qrexec" log --format='%h %an <%ae> | committer %cn <%ce> | %s' "$BASE_qrexec"..HEAD
git -C "$WORK/qubes-anaconda" log --format='%h %an <%ae> | committer %cn <%ce> | %s' "$BASE_anaconda"..HEAD
git -C "$WORK/qubes-core-agent-linux" log --format='%h %an <%ae> | committer %cn <%ce> | %s' "$BASE_agent"..HEAD
if git -C "$WORK/qubes-core-qrexec" log "$BASE_qrexec"..HEAD --format=%B | grep -qi '^co-authored-by'; then
    echo "FAIL: Co-authored-by found"; FAILS=$((FAILS + 1)); else echo "PASS: no Co-authored-by trailer"; fi

# ---------------------------------------------------------------- vchan-socket
if [ -z "${VCHAN_PREFIX:-}" ]; then
    say "build qubes-core-vchan-socket (needed by the socket backend of libqrexec)"
    git clone -q https://github.com/QubesOS/qubes-core-vchan-socket.git "$WORK/vchan" &&
    make -s -C "$WORK/vchan" all CFLAGS="-O2 -g -Wno-error" > "$WORK/vchan.log" 2>&1 &&
    make -s -C "$WORK/vchan" install DESTDIR="$WORK/vchan-root" PREFIX=/usr LIBDIR=/usr/lib >> "$WORK/vchan.log" 2>&1 ||
        { tail "$WORK/vchan.log"; echo "setup error: vchan-socket"; exit 2; }
    VCHAN_PREFIX=$WORK/vchan-root/usr
    sed -i "s|^prefix=.*|prefix=$VCHAN_PREFIX|; s|^includedir=.*|includedir=$VCHAN_PREFIX/include|; s|^libdir=.*|libdir=$VCHAN_PREFIX/lib|" \
        "$VCHAN_PREFIX"/lib/pkgconfig/*.pc
fi
export PKG_CONFIG_PATH=$VCHAN_PREFIX/lib/pkgconfig

# ------------------------------------------------------------ 1. qubesd_call2
QR=$WORK/qubes-core-qrexec
snapshot qubes-core-qrexec HEAD "$WORK/qr-post"
snapshot qubes-core-qrexec HEAD "$WORK/qr-pre"
git -C "$QR" show "$BASE_qrexec":libqrexec/ioall.c > "$WORK/qr-pre/libqrexec/ioall.c" || die "no base ioall.c"
for variant in pre post; do
    for cc in gcc clang; do
        say "W54-T1-03  libqrexec/test-ioall  ($variant-fix ioall.c, $cc, -Wall -Wextra -Werror -fsanitize=address,undefined)"
        want=pass; [ $variant = pre ] && want=fail
        FAIL_RE='qubesd socket closed 2 times' \
        expect $want "qubesd_call2 closes its socket once, $variant-fix, $cc" bash -c '
            cd "$1/libqrexec" &&
            export CC=$2 CFLAGS="-fsanitize=address,undefined" LDFLAGS="-fsanitize=address,undefined -L$3/lib -Wl,-rpath,$3/lib" ASAN_OPTIONS=leak_check_at_exit=0 &&
            make -s BACKEND_VMM=socket clean &&
            make BACKEND_VMM=socket check 2>&1 | grep -v "^Package vchan\|^Perhaps\|^to the PKG\|^Package .vchan.\|^make\|^\(gcc\|clang\|cc\) "
            exit ${PIPESTATUS[0]}' _ "$WORK/qr-$variant" "$cc" "$VCHAN_PREFIX"
    done
done

# ------------------------------------------- 2. qrexec-daemon with many clients
build_qrexec() { # dir: build libqrexec, agent and daemon the way run-tests does (no sanitizers)
    # The agent man page needs pandoc and no test reads it: build the programs only.
    ( cd "$1" && export CC=gcc LDFLAGS="-L$VCHAN_PREFIX/lib -Wl,-rpath,$VCHAN_PREFIX/lib" &&
      for target in "libqrexec all" "agent qrexec-agent qrexec-client-vm qrexec-fork-server" "daemon all"; do
          set -- $target; d=$1; shift
          make -s -C "$d" BACKEND_VMM=socket clean "$@" > "$WORK/build-$d.log" 2>&1 ||
              { tail -n 20 "$WORK/build-$d.log"; echo "build of $d failed"; exit 1; }
      done
      test -x daemon/qrexec-daemon && test -x agent/qrexec-agent )
}
snapshot qubes-core-qrexec HEAD "$WORK/qd-pre"
git -C "$QR" show "$BASE_qrexec":daemon/qrexec-daemon.c > "$WORK/qd-pre/daemon/qrexec-daemon.c" || die "no base qrexec-daemon.c"
for variant in pre post; do
    dir=$WORK/qd-$variant; [ $variant = post ] && dir=$WORK/qr-post
    build_qrexec "$dir" || die "cannot build qrexec ($variant)"
    say "W54-T1-04  qrexec/tests/socket/daemon.py::test_too_many_clients  ($variant-fix qrexec-daemon)"
    grep -n 'too many clients' "$dir/daemon/qrexec-daemon.c"
    want=pass; [ $variant = pre ] && want=fail
    FAIL_RE='qrexec-daemon.c:[0-9]+:handle_new_client: too many clients \?' \
    expect $want "qrexec-daemon with MAX_FDS+10 clients, $variant-fix" \
        bash -c 'cd "$1" && exec "$2" -m pytest -p no:cacheprovider -W ignore -o "python_files=*.py" -v qrexec/tests/socket/daemon.py -k too_many_clients' _ "$dir" "$PYTHON"
done
say "W54-T1-04  regression: whole socket suite (TestDaemon, TestClient) with the fixed daemon"
TAIL=4 expect pass "qrexec socket suite, post-fix" \
    bash -c 'cd "$1" && exec "$2" -m pytest -p no:cacheprovider -W ignore -o "python_files=*.py" qrexec/tests/socket/daemon.py' _ "$WORK/qr-post" "$PYTHON"
say "black -l80 on the changed Python test files"
expect pass "black" "$PYTHON" -m black -l80 --check "$WORK/qr-post/qrexec/tests/socket/daemon.py" "$WORK/qr-post/qrexec/tests/socket/qrexec.py"

# ------------------------------------------------------------ 3. qubes-anaconda
say "W54-T1-05  anaconda-41.35 with the whole Qubes patch queue"
TARBALL=${ANACONDA_TARBALL:-$WORK/anaconda-41.35.tar.bz2}
[ -f "$TARBALL" ] || curl -fsSL -o "$TARBALL" https://ftp.qubes-os.org/distfiles/anaconda-41.35.tar.bz2 || die "cannot download the anaconda tarball"
AN=$WORK/qubes-anaconda
expected=$(cut -d' ' -f1 "$AN/anaconda-41.35.tar.bz2.sha512")
actual=$(sha512sum "$TARBALL" | cut -d' ' -f1)
[ "$expected" = "$actual" ] && echo "PASS: tarball sha512 matches anaconda-41.35.tar.bz2.sha512" || { echo "FAIL: tarball sha512"; FAILS=$((FAILS + 1)); }
for variant in pre post; do
    tree=$WORK/anaconda-$variant; mkdir "$tree"; tar xjf "$TARBALL" -C "$tree" --strip-components=1
    rev=HEAD; [ $variant = pre ] && rev=$BASE_anaconda
    bad=0
    for p in $(git -C "$AN" ls-tree --name-only "$rev" | grep '^[0-9][0-9][0-9][0-9]-.*\.patch$'); do
        git -C "$AN" show "$rev:$p" | patch -d "$tree" -p1 -s --no-backup-if-mismatch > "$WORK/patch.log" 2>&1 || { echo "patch $p failed"; cat "$WORK/patch.log"; bad=1; }
    done
    [ $bad = 0 ] && echo "PASS: all 47 patches apply cleanly ($variant-fix queue, like %autosetup -p1)" || { echo "FAIL: patch queue ($variant-fix)"; FAILS=$((FAILS + 1)); }
    want=pass; [ $variant = pre ] && want=fail
    FAIL_RE='^AST   StorageSection\.ibft has @property: False$' \
    TAIL=10 expect $want "StorageSection.ibft is a property evaluating to bool, $variant-fix" python3 "$OUT/tests/check_ibft.py" "$tree"
done
say "python3 -m py_compile on the patched file"
expect pass "py_compile storage.py" python3 -m py_compile "$WORK/anaconda-post/pyanaconda/core/configuration/storage.py"

# --------------------------------------------------------- 4. tinyproxy filter
AG=$WORK/qubes-core-agent-linux
snapshot qubes-core-agent-linux HEAD "$WORK/ag-post"
snapshot qubes-core-agent-linux HEAD "$WORK/ag-pre"
git -C "$AG" archive "$BASE_agent" network | tar x -C "$WORK/ag-pre" || die "no base network/"
for variant in pre post; do
    say "W54-T1-01  tinyproxy with the $variant-fix network/tinyproxy-updates.conf and updates-blacklist"
    want=pass; [ $variant = pre ] && want=fail
    FAIL_RE='^FAIL GET  localhost +filtered \(status 200, reached loopback service: True\)' \
    TAIL=60 expect $want "tinyproxy filter probe, $variant-fix" \
        env TINYPROXY="$TINYPROXY" unshare -mn python3 "$OUT/tests/check_updates_proxy.py" "$WORK/ag-$variant"
done
for variant in pre post; do
    say "W54-T1-01  qubesagent/test_updates_blacklist.py ($variant-fix blacklist)"
    want=pass; [ $variant = pre ] && want=fail
    # The pre-fix blacklist must miss a known loopback host (an assertion
    # failure of test_010 only); a grep failure (status 2, "matcher error")
    # makes the other tests fail too and is rejected.
    FAIL_RE="^FAIL: test_010_loopback_filtered .* \(host='localhost'\)\$" \
    REJECT_RE='not found in \(0, 1\)|^grep: |^ERROR: |^FAIL: test_(000|020)_' \
    TAIL=6 expect $want "unit test, $variant-fix" \
        bash -c 'cd "$1" && python3 -m unittest qubesagent.test_updates_blacklist 2>&1' _ "$WORK/ag-$variant"
done
say "regression: existing unit test of a neighbouring network script (test_firewall needs the qubesdb module, absent here)"
TAIL=5 expect pass "test_qubes_iptables" bash -c 'cd "$1" && python3 -m unittest qubesagent.test_qubes_iptables 2>&1 | tail -n 4; exit ${PIPESTATUS[0]}' _ "$WORK/ag-post"

say "summary"
if [ $FAILS = 0 ]; then echo "ALL CHECKS BEHAVED AS EXPECTED (pre-fix failing, post-fix passing)"; else echo "$FAILS CHECK(S) DID NOT BEHAVE AS EXPECTED"; fi
rm -rf "$WORK"
exit $((FAILS ? 1 : 0))
