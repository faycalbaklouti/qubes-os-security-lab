#!/bin/bash
# Apply the patches to fresh clones, compare the trees with trees.json, and run
# every harness on the base tree (it must fail) and on the patched tree (it
# must pass).
#
# QUBES_REPOS_DIR must hold clones of qubes-core-agent-windows,
# qubes-core-agent-linux, qubes-linux-utils, qubes-windows-utils,
# qubes-core-vchan-xen and qubes-core-qubesdb. PWSH may name the pwsh binary;
# without it, pwsh from PATH or a portable copy in a standard location is used.
# Needs git, gcc, make, python3 and PowerShell. The check with
# x86_64-w64-mingw32-gcc runs when that compiler is installed.
set -u
OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-win-agent-pkg.XXXXXX)"
if [ -z "${PWSH:-}" ]; then
    PWSH=pwsh
    if ! command -v pwsh >/dev/null; then
        for p in /opt/microsoft/powershell/7/pwsh /tmp/pwsh7/pwsh/pwsh /tmp/pwsh-7.4/pwsh; do
            if [ -x "$p" ]; then PWSH="$p"; break; fi
        done
    fi
fi
export PWSH
trap 'rm -rf -- "$RUN"' EXIT

fails=0
pass() { echo "PASS $*"; }
fail() { echo "FAIL $*"; fails=$((fails + 1)); }

command -v "$PWSH" >/dev/null || { echo "PowerShell not found, set PWSH"; exit 2; }
echo "PowerShell $("$PWSH" -NoProfile -Command '$PSVersionTable.PSVersion.ToString()')"
echo "gcc $(gcc -dumpfullversion)"

echo
echo "== Apply the patches and compare the trees"
for repo in qubes-core-agent-windows qubes-core-agent-linux; do
    short="${repo#qubes-}"
    base="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["bases"][sys.argv[2]])' "$OUT/trees.json" "$short")"
    git clone -q "$REPOS_DIR/$repo" "$RUN/$repo" || { fail "clone $repo"; continue; }
    git -C "$RUN/$repo" checkout -q "$base" || { fail "checkout $base"; continue; }
    mkdir "$RUN/$short-base"
    git -C "$RUN/$repo" archive HEAD | tar -x -C "$RUN/$short-base"
    echo "$repo base $(git -C "$RUN/$repo" rev-parse --short=12 HEAD)"
    python3 -c '
import json, sys
for p in json.load(open(sys.argv[1]))["patches"]:
    if p["repo"] == sys.argv[2]:
        print(p["patch"], p["tree"])' "$OUT/trees.json" "$short" > "$RUN/patches.list"
    while read -r patch tree; do
        if GIT_COMMITTER_NAME=verify GIT_COMMITTER_EMAIL=verify@example.org \
            git -C "$RUN/$repo" -c commit.gpgsign=false am -q "$OUT/patches/$patch" 2>"$RUN/am.err"; then
            got="$(git -C "$RUN/$repo" rev-parse 'HEAD^{tree}')"
            if [ "$got" = "$tree" ]; then pass "$patch tree $tree"; else fail "$patch tree $got, expected $tree"; fi
        else
            fail "$patch does not apply"; cat "$RUN/am.err"; break
        fi
    done < "$RUN/patches.list"
    mv "$RUN/$repo" "$RUN/$short"
done

# expect_fail_then_pass NAME BASE-COMMAND PATCHED-COMMAND
expect_fail_then_pass() {
    local name="$1" base_cmd="$2" new_cmd="$3"
    echo "-- $name, base tree (must fail)"
    if eval "$base_cmd" >"$RUN/base.log" 2>&1; then
        fail "$name passes on the base tree"; tail -20 "$RUN/base.log"
    else
        grep -E '^(FAIL|ok  |failed cases|[A-Za-z_.0-9]+Error|AssertionError|Ran |FAILED|OK)' "$RUN/base.log" | grep -v '^ok ' | head -12
        pass "$name fails on the base tree"
    fi
    echo "-- $name, patched tree (must pass)"
    if eval "$new_cmd" >"$RUN/new.log" 2>&1; then
        tail -4 "$RUN/new.log"
        pass "$name passes on the patched tree"
    else
        fail "$name fails on the patched tree"; tail -30 "$RUN/new.log"
    fi
}

H="$OUT/harnesses"

echo
echo "== Windows: open-url.c"
expect_fail_then_pass "open-url" \
    "bash '$H/open-url/run.sh' '$RUN/core-agent-windows-base' '$RUN/w-open-base'" \
    "bash '$H/open-url/run.sh' '$RUN/core-agent-windows' '$RUN/w-open-new'"

echo
echo "== Windows: VMExec.ps1 and VMExec-Decode.ps1"
expect_fail_then_pass "vmexec" \
    "bash '$H/vmexec/run.sh' '$RUN/core-agent-windows-base' '$RUN/core-agent-linux-base' '$RUN/w-vmexec-base'" \
    "bash '$H/vmexec/run.sh' '$RUN/core-agent-windows' '$RUN/core-agent-linux' '$RUN/w-vmexec-new'"

echo
echo "== Windows: StartChild() in qrexec-wrapper.c"
expect_fail_then_pass "qrexec-wrapper" \
    "bash '$H/qrexec-wrapper/run.sh' '$RUN/core-agent-windows-base' '$RUN/w-wrapper-base'" \
    "bash '$H/qrexec-wrapper/run.sh' '$RUN/core-agent-windows' '$RUN/w-wrapper-new'"

echo
echo "== Windows: MinGW syntax check of the changed C files (patched tree)"
if command -v x86_64-w64-mingw32-gcc >/dev/null; then
    mkdir -p "$RUN/shim"
    echo '#include <pathcch.h>' > "$RUN/shim/PathCch.h"
    for f in src/qubes-rpc-services/open-url/open-url.c src/qrexec-agent/qrexec-agent.c src/qrexec-wrapper/qrexec-wrapper.c; do
        if (cd "$RUN/core-agent-windows" && x86_64-w64-mingw32-gcc -fsyntax-only -Wall -DUNICODE -D_UNICODE \
            -D_WIN32_WINNT=0x0A00 -Wno-unknown-pragmas -Wno-pointer-to-int-cast \
            -I"$RUN/shim" -I"$REPOS_DIR/qubes-windows-utils/include" \
            -I"$REPOS_DIR/qubes-core-vchan-xen/windows/include" \
            -I"$REPOS_DIR/qubes-core-qubesdb/include" \
            -Isrc/qrexec-agent -Isrc/qrexec-wrapper "$f") >"$RUN/mingw.log" 2>&1 \
            && [ ! -s "$RUN/mingw.log" ]; then
            pass "mingw: $f compiles without warnings"
        else
            fail "mingw: $f"; head -20 "$RUN/mingw.log"
        fi
    done
else
    echo "SKIP no x86_64-w64-mingw32-gcc"
fi

echo
echo "== Linux: build libqubes-pure and qubes-fs-tree-check"
cp -a "$REPOS_DIR/qubes-linux-utils" "$RUN/linux-utils"
(cd "$RUN/linux-utils/qrexec-lib" && NO_REBUILD_TABLE=1 make -s libqubes-pure.so.0 libqubes-pure.so >/dev/null 2>&1) \
    || fail "build libqubes-pure"
mkdir -p "$RUN/inc/qubes"
cp "$RUN/linux-utils/qrexec-lib/pure.h" "$RUN/inc/qubes/"
cp "$RUN/linux-utils/qrexec-lib/libqubes-rpc-filecopy.h" "$RUN/inc/"
LIB="$RUN/linux-utils/qrexec-lib"
# the base tree runs the tests of the patched tree
for f in qubesagent/test_tools.py qubesagent/test_package_managers.py; do
    cp "$RUN/core-agent-linux/$f" "$RUN/core-agent-linux-base/$f"
done
for t in core-agent-linux-base core-agent-linux; do
    make -s -C "$RUN/$t/qubes-rpc" qubes-fs-tree-check CPPFLAGS="-I$RUN/inc" \
        LDFLAGS="-L$LIB -Wl,-rpath,$LIB" >"$RUN/make-$t.log" 2>&1 \
        && pass "$t: qubes-fs-tree-check builds with -Wall -Wextra -Werror" \
        || { fail "$t: build"; cat "$RUN/make-$t.log"; }
done

unit() { (cd "$RUN/$1" && PYTHONPATH=. python3 -m unittest "${@:2}" -v); }

echo
echo "== Linux: qubes-fs-tree-check"
expect_fail_then_pass "test_tools.TestFsTreeCheck" \
    "unit core-agent-linux-base qubesagent.test_tools.TestFsTreeCheck" \
    "unit core-agent-linux qubesagent.test_tools.TestFsTreeCheck"

echo
echo "== Linux: qubes-download-dom0-updates.sh"
expect_fail_then_pass "test_package_managers.TestDownloadDom0Updates" \
    "unit core-agent-linux-base qubesagent.test_package_managers.TestDownloadDom0Updates" \
    "unit core-agent-linux qubesagent.test_package_managers.TestDownloadDom0Updates"

echo
echo "== Linux: dnf-plugin-downloadurl.py"
expect_fail_then_pass "test_package_managers.TestDnfPluginDownloadUrl" \
    "unit core-agent-linux-base qubesagent.test_package_managers.TestDnfPluginDownloadUrl" \
    "unit core-agent-linux qubesagent.test_package_managers.TestDnfPluginDownloadUrl"

echo
echo "== Linux: shellcheck and the whole unit test suite on the patched tree"
if command -v shellcheck >/dev/null; then
    if (cd "$RUN/core-agent-linux" && shellcheck -e SC1117 package-managers/qubes-download-dom0-updates.sh); then
        pass "shellcheck qubes-download-dom0-updates.sh"
    else
        fail "shellcheck"
    fi
else
    echo "SKIP no shellcheck"
fi
if (cd "$RUN/core-agent-linux" && PYTHONPATH=.:test-packages python3 -m unittest discover -p 'test_*.py') >"$RUN/all.log" 2>&1; then
    tail -4 "$RUN/all.log"
    pass "all unit tests of qubes-core-agent-linux"
else
    fail "unit tests"; tail -30 "$RUN/all.log"
fi

echo
if [ "$fails" -eq 0 ]; then
    echo "RESULT: all checks passed"
else
    echo "RESULT: $fails check(s) failed"
fi
exit "$fails"
