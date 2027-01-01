#!/usr/bin/env bash
# Rebuilds every patched tree from patches/ on the pinned base commits and
# checks it. Usage (stdout and stderr carry the whole report):
#   REPOS_DIR=<dir holding the clones> bash verify.sh > verification.log 2>&1
# REPOS_DIR needs clones of the four patched repositories and of
# qubes-core-admin, qubes-core-admin-client and qubes-core-qrexec, which the
# tests import unpatched. A clone of qubes-linux-utils is used if present;
# without it a small stand-in for its imgconverter module is used, because no
# test here draws an icon.
# Other settings: PYTHON (interpreter with PyGObject, gbulb, pyinotify,
# ansible_runner, a PyQt6 binding with pyuic6, pytest, pytest-qt, qasync and
# lxml; default: ../work/venv/bin/python next to this script if it exists,
# else python3) and RCC (Qt resource compiler for the qubes-manager forms;
# default: /usr/lib/qt6/libexec/rcc, else the PySide6 copy next to PYTHON).
# pyuic6 is looked up in the directory of PYTHON first. The tests replace xhost, the qrexec tools and the
# appmenu subprocesses with stand-ins and run against a private Xvfb, so nothing
# is shut down, mounted, sent or installed. Exit status 2 means a setup error;
# such a run says nothing about the patches.
set -u -o pipefail

OUT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
FAILS=0

die() { echo "setup error: $*" >&2; exit 2; }
ok() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; FAILS=$((FAILS + 1)); }

REPOS_DIR="${REPOS_DIR:-}"
[ -n "$REPOS_DIR" ] && [ -d "$REPOS_DIR" ] || die "REPOS_DIR must name a directory holding the clones"
REPOS_DIR=$(cd "$REPOS_DIR" && pwd)
if [ -z "${PYTHON:-}" ]; then
    if [ -x "$OUT/../work/venv/bin/python" ]; then
        PYTHON=$OUT/../work/venv/bin/python
    else
        PYTHON=python3
    fi
fi
command -v "$PYTHON" > /dev/null || die "missing tool: $PYTHON"
PYTHON=$(command -v "$PYTHON")
PATH=$(dirname "$PYTHON"):$PATH
if [ -z "${RCC:-}" ]; then
    RCC=/usr/lib/qt6/libexec/rcc
    [ -x "$RCC" ] || RCC=$(find "$(dirname "$PYTHON")/.." -path '*/PySide6/Qt/libexec/rcc' -type f 2> /dev/null | head -n 1)
fi
for tool in git shellcheck gcc Xvfb xrandr xvfb-run dash make pyuic6; do
    command -v "$tool" > /dev/null || die "missing tool: $tool"
done
[ -x "$RCC" ] || die "RCC must name the Qt resource compiler"
for module in gi gbulb pyinotify ansible_runner PyQt6.QtWidgets pytestqt qasync pytest lxml; do
    "$PYTHON" -c "import $module" 2> /dev/null || die "$PYTHON cannot import $module"
done
"$PYTHON" -c 'import gi; gi.require_version("Gtk", "3.0"); from gi.repository import Gtk' \
    2> /dev/null || die "$PYTHON cannot load Gtk 3"
for dep in qubes-core-admin qubes-core-admin-client qubes-core-qrexec; do
    [ -d "$REPOS_DIR/$dep/.git" ] || die "missing clone: $dep"
done

SCR=$(mktemp -d) || die "mktemp failed"
trap 'rm -rf "$SCR"' EXIT
export HOME="$SCR/home"
mkdir -p "$HOME"
export PYTHONDONTWRITEBYTECODE=1 QT_QPA_PLATFORM=offscreen

AUTHOR_NAME=faycalbaklouti
AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$AUTHOR_NAME GIT_COMMITTER_EMAIL=$AUTHOR_EMAIL
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

REPOS=(qubes-gui-daemon qubes-desktop-linux-common
       qubes-desktop-linux-manager qubes-manager)

tjson() { # repo field
    python3 - "$OUT/trees.json" "$1" "$2" <<'PY' || die "cannot read trees.json"
import json, sys
path, repo, field = sys.argv[1:4]
for entry in json.load(open(path))["repositories"]:
    if entry["repo"] == "QubesOS/" + repo:
        print(entry[field])
        break
else:
    sys.exit(1)
PY
}

# Modules that the tests import from the unpatched dependency clones.
DLC_SUITE="qubesappmenus.tests.TC_00_Appmenus.test_000_appmenus_ext_menu_items_feature_change_updates_menu \
qubesappmenus.tests.TC_00_Appmenus.test_000_appmenus_ext_dispvm_feature_needs_property \
qubesappmenus.tests.TC_00_Appmenus.test_008_appmenus_update_when_template_for_dispvms_enabled"
if [ -d "$REPOS_DIR/qubes-linux-utils/imgconverter" ]; then
    IMGCONV=$REPOS_DIR/qubes-linux-utils/imgconverter
    DLC_SUITE=qubesappmenus.tests
    echo "imgconverter: qubes-linux-utils clone, full appmenus suite"
else
    echo "imgconverter: stand-in module, three appmenus tests"
    IMGCONV=$SCR/imgconverter-stand-in
    mkdir -p "$IMGCONV/qubesimgconverter"
    cat > "$IMGCONV/qubesimgconverter/__init__.py" <<'PY'
class Image:
    pass


def tint(src, dst, color):
    raise NotImplementedError


def hex_to_int(value):
    raise NotImplementedError
PY
fi
CORE_PATH=$REPOS_DIR/qubes-core-admin:$REPOS_DIR/qubes-core-admin-client:$REPOS_DIR/qubes-core-qrexec

echo "git: $(git --version)"
echo "python: $("$PYTHON" --version 2>&1)"
echo "pytest: $("$PYTHON" -m pytest --version 2>&1 | head -n 1)"
echo "gcc: $(gcc --version | head -n 1)"
echo "shellcheck: $(shellcheck --version | sed -n 's/^version: //p')"
echo "dash: $(dpkg-query -W -f='${Version}' dash 2> /dev/null || echo unknown)"

# 1. Rebuild each tree from its patch series and compare with trees.json.
for r in "${REPOS[@]}"; do
    base=$(tjson "$r" base)
    [ -d "$REPOS_DIR/$r/.git" ] || die "missing clone: $r"
    git -C "$REPOS_DIR/$r" cat-file -e "$base^{commit}" 2> /dev/null \
        || die "$r: base commit $base is not in the clone"
    git clone -q --no-checkout --shared "$REPOS_DIR/$r" "$SCR/$r" || die "clone $r"
    git -C "$SCR/$r" checkout -q --detach "$base" || die "checkout $r"
    if ! git -C "$SCR/$r" am -q --committer-date-is-author-date \
            "$OUT/patches/$r"/*.patch > "$SCR/am.out" 2>&1; then
        cat "$SCR/am.out"
        fail "$r: patch series does not apply to $base"
        continue
    fi
    head=$(git -C "$SCR/$r" rev-parse HEAD)
    tree=$(git -C "$SCR/$r" rev-parse 'HEAD^{tree}')
    if [ "$head" = "$(tjson "$r" head)" ] && [ "$tree" = "$(tjson "$r" tree)" ]; then
        ok "$r: rebuilt commit $head, tree $tree"
    else
        fail "$r: rebuilt $head / $tree differs from trees.json"
    fi
    want=$(tjson "$r" patches_sha256)
    have=$(cd "$OUT/patches/$r" && sha256sum -- *.patch | sha256sum | cut -d' ' -f1)
    if [ "$want" = "$have" ]; then
        ok "$r: patch files match their recorded checksum"
    else
        fail "$r: patch files differ from the checksum in trees.json"
    fi
    rm -rf "$SCR/fp"
    git -C "$SCR/$r" format-patch -q --no-signature --zero-commit -o "$SCR/fp" "$base..HEAD"
    if diff -r "$SCR/fp" "$OUT/patches/$r" > /dev/null; then
        ok "$r: patch files equal format-patch of the rebuilt commits"
    else
        fail "$r: patch files differ from format-patch of the rebuilt commits"
    fi
done

# 2. Commit hygiene: identity, equal dates, no trailers, clean whitespace.
for r in "${REPOS[@]}"; do
    base=$(tjson "$r" base)
    d=$SCR/$r
    bad=$(git -C "$d" log --format='%an|%ae|%cn|%ce|%ad|%cd' --date=raw "$base..HEAD" \
        | awk -F'|' -v n="$AUTHOR_NAME" -v e="$AUTHOR_EMAIL" \
            '!($1 == n && $2 == e && $3 == n && $4 == e && $5 == $6) { c++ } END { print c + 0 }')
    if [ "$bad" = 0 ]; then
        ok "$r: author and committer are $AUTHOR_NAME with equal dates on every commit"
    else
        fail "$r: $bad commits with a wrong identity or unequal dates"
    fi
    if git -C "$d" log --format=%B "$base..HEAD" | grep -qiE '^(Signed-off-by|Co-authored-by):'; then
        fail "$r: a commit message carries a Signed-off-by or Co-authored-by trailer"
    else
        ok "$r: no Signed-off-by or Co-authored-by trailers"
    fi
    git -C "$d" diff --check "$base" HEAD > /dev/null
    rc=$?
    if [ "$rc" -eq 0 ]; then ok "$r: git diff --check rc=0"; else fail "$r: git diff --check rc=$rc"; fi
done

# run_test repo dir tests-args ; output goes to $SCR/run.out. The exit status
# is the test runner's: 0 pass, 1 test failure, anything else a setup problem.
run_test() {
    local repo=$1 dir=$2 spec=$3
    case "$repo" in
    qubes-desktop-linux-manager)
        # shellcheck disable=SC2086
        (cd "$dir" && PYTHONPATH=$CORE_PATH xvfb-run -a "$PYTHON" -m pytest -q \
            -p no:cacheprovider -p no:warnings $spec) ;;
    qubes-manager)
        (cd "$dir" && PATH="$(dirname "$(command -v "$PYTHON")"):$PATH" make ui res RCC="$RCC" \
            > "$SCR/make.out" 2>&1) || { cat "$SCR/make.out"; return 2; }
        # shellcheck disable=SC2086
        (cd "$dir" && PYTHONPATH=$CORE_PATH:$IMGCONV:. xvfb-run -a "$PYTHON" -m pytest -q \
            -p no:cacheprovider -p no:warnings $spec) ;;
    qubes-desktop-linux-common)
        # shellcheck disable=SC2086
        (cd "$dir" && PYTHONPATH=$CORE_PATH:$IMGCONV "$PYTHON" -m unittest $spec) ;;
    qubes-gui-daemon)
        # shellcheck disable=SC2086
        (cd "$dir" && PYTHONPATH=$CORE_PATH "$PYTHON" -m unittest $spec) ;;
    esac > "$SCR/run.out" 2>&1
}

# 3. Three arms for every fix: red without it, green with it, red when reverted.
# repo|fix subject|test files copied onto the base for the red arm|test selection|text the red output must contain
CASES=(
"qubes-desktop-linux-manager|Don't force shut down a qube when the dialog is cancelled|qui/tests/test_domains.py|qui/tests/test_domains.py::test_force_shutdown_only_after_confirmation|AssertionError"
"qubes-manager|qube_manager: don't crash on a malformed os-eol feature|qubesmanager/tests/test_qube_manager.py|qubesmanager/tests/test_qube_manager.py::test_vm_info_os_eol[not-a-date-] qubesmanager/tests/test_qube_manager.py::test_vm_info_os_eol[2025-13-45-]|ValueError"
"qubes-manager|qube_manager: ignore removing a qube that is not listed|qubesmanager/tests/test_qube_manager.py|qubesmanager/tests/test_qube_manager.py::test_domain_delete_of_qube_that_was_never_listed|StopIteration"
"qubes-desktop-linux-common|appmenus: update the menu when menu-items is unset|qubesappmenus/tests.py|qubesappmenus.tests.TC_00_Appmenus.test_000_appmenus_ext_menu_items_feature_change_updates_menu|domain-feature-delete:menu-items"
"qubes-gui-daemon|gui-daemon: use POSIX redirection in qubes-localgroup.sh|qubesguidaemon/tests/test_localgroup.py|qubesguidaemon.tests.test_localgroup|Bad fd number"
"qubes-gui-daemon|watch-screen-layout-changes: reset signals for the handler|qubesguidaemon/tests/test_watch_screen_layout.py|qubesguidaemon.tests.test_watch_screen_layout|SigBlk"
)

for c in "${CASES[@]}"; do
    IFS='|' read -r repo subject tfiles tspec texpect <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    fix=$(git -C "$d" log --format='%H%x09%s' "$base..HEAD" \
        | awk -F'\t' -v s="$subject" '$2 == s { print $1 }' | sed -n '1p')
    if [ -z "$fix" ]; then fail "$repo: no commit titled '$subject'"; continue; fi
    head=$(git -C "$d" rev-parse HEAD)

    run_test "$repo" "$d" "$tspec"
    rc=$?
    if [ "$rc" -eq 0 ]; then
        ok "$repo: '$subject': test passes with the fix"
    elif [ "$rc" -eq 1 ]; then
        tail -n 20 "$SCR/run.out"; fail "$repo: '$subject': test fails with the fix"
    else
        tail -n 20 "$SCR/run.out"; die "$repo: '$subject': test runner exit code $rc with the fix"
    fi

    wt=$SCR/wt-a
    git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
    # shellcheck disable=SC2086
    git -C "$wt" checkout -q "$head" -- $tfiles || die "cannot copy tests for $repo"
    run_test "$repo" "$wt" "$tspec"
    rc=$?
    if [ "$rc" -eq 0 ]; then
        fail "$repo: '$subject': test passes on the base"
    elif [ "$rc" -eq 1 ]; then
        if grep -qF -- "$texpect" "$SCR/run.out"; then
            ok "$repo: '$subject': test fails on the base ($texpect)"
        else
            tail -n 20 "$SCR/run.out"; fail "$repo: '$subject': test fails on the base for another reason"
        fi
    else
        tail -n 20 "$SCR/run.out"; die "$repo: '$subject': test runner exit code $rc on the base"
    fi
    git -C "$d" worktree remove --force "$wt"

    wt=$SCR/wt-c
    git -C "$d" worktree add -q --detach "$wt" "$head" || die "worktree for $repo"
    if ! git -C "$wt" revert --no-commit "$fix" > /dev/null 2>&1; then
        fail "$repo: '$subject': cannot revert the fix"
    else
        run_test "$repo" "$wt" "$tspec"
        rc=$?
        if [ "$rc" -eq 0 ]; then
            fail "$repo: '$subject': test passes with the fix reverted"
        elif [ "$rc" -eq 1 ]; then
            if grep -qF -- "$texpect" "$SCR/run.out"; then
                ok "$repo: '$subject': test fails with the fix reverted ($texpect)"
            else
                tail -n 20 "$SCR/run.out"
                fail "$repo: '$subject': test fails with the fix reverted for another reason"
            fi
        else
            tail -n 20 "$SCR/run.out"
            die "$repo: '$subject': test runner exit code $rc with the fix reverted"
        fi
    fi
    git -C "$d" worktree remove --force "$wt"
done

# 4. Normal use: these tests pass on the base and on the patched tree.
# repo|test files copied onto the base|test selection
KEEP=(
"qubes-desktop-linux-manager|qui/tests/test_domains.py|qui/tests/test_domains.py::test_force_shutdown_only_after_confirmation[force-shutdown]"
"qubes-manager|qubesmanager/tests/test_qube_manager.py|qubesmanager/tests/test_qube_manager.py::test_vm_info_os_eol[2000-01-01-eol] qubesmanager/tests/test_qube_manager.py::test_vm_info_os_eol[2999-01-01-]"
"qubes-desktop-linux-common||qubesappmenus.tests.TC_00_Appmenus.test_000_appmenus_ext_dispvm_feature_needs_property qubesappmenus.tests.TC_00_Appmenus.test_008_appmenus_update_when_template_for_dispvms_enabled"
"qubes-gui-daemon||qubesguidaemon.tests.test_mic"
)

for c in "${KEEP[@]}"; do
    IFS='|' read -r repo tfiles tspec <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    head=$(git -C "$d" rev-parse HEAD)
    for arm in base patched; do
        if [ "$arm" = base ]; then
            wt=$SCR/wt-k
            git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
            if [ -n "$tfiles" ]; then
                # shellcheck disable=SC2086
                git -C "$wt" checkout -q "$head" -- $tfiles || die "cannot copy tests for $repo"
            fi
        else
            wt=$d
        fi
        run_test "$repo" "$wt" "$tspec"
        rc=$?
        if [ "$rc" -eq 0 ]; then
            ok "$repo: $tspec passes on the $arm tree"
        elif [ "$rc" -eq 1 ]; then
            tail -n 20 "$SCR/run.out"; fail "$repo: $tspec fails on the $arm tree"
        else
            tail -n 20 "$SCR/run.out"; die "$repo: test runner exit code $rc on the $arm tree"
        fi
        [ "$arm" = base ] && git -C "$d" worktree remove --force "$wt"
    done
done

# 5. Every new and existing test of the touched suites passes on the patched tree.
ALL=(
"qubes-desktop-linux-manager|qui/tests/test_domains.py"
"qubes-manager|qubesmanager/tests/test_qube_manager.py"
"qubes-desktop-linux-common|$DLC_SUITE"
"qubes-gui-daemon|qubesguidaemon.tests.test_localgroup qubesguidaemon.tests.test_watch_screen_layout qubesguidaemon.tests.test_mic"
)
for c in "${ALL[@]}"; do
    IFS='|' read -r repo tspec <<< "$c"
    run_test "$repo" "$SCR/$repo" "$tspec"
    rc=$?
    if [ "$rc" -eq 0 ]; then
        ok "$repo: suites pass on the patched tree ($(grep -Eo '(Ran [0-9]+ tests?|[0-9]+ passed)' "$SCR/run.out" | tail -n 1))"
    elif [ "$rc" -eq 1 ]; then
        tail -n 20 "$SCR/run.out"; fail "$repo: suites fail on the patched tree"
    else
        tail -n 20 "$SCR/run.out"; die "$repo: test runner exit code $rc on the patched tree"
    fi
done

# 6. Syntax and lint of the changed files.
sc_count() { # dir file...
    local dir=$1; shift
    (cd "$dir" && shellcheck -x -e SC1117 -f gcc "$@" 2> /dev/null | wc -l)
}
check_shell() { # repo file...
    local repo=$1; shift
    local d=$SCR/$repo base
    base=$(tjson "$repo" base)
    git -C "$d" worktree add -q --detach "$SCR/wt-l" "$base" || die "worktree for $repo"
    local before after
    before=$(sc_count "$SCR/wt-l" "$@")
    after=$(sc_count "$d" "$@")
    git -C "$d" worktree remove --force "$SCR/wt-l"
    for f in "$@"; do
        bash -n "$d/$f" || fail "$repo: bash -n $f"
    done
    if [ "$after" -le "$before" ]; then
        ok "$repo: shellcheck findings $before on the base, $after patched"
    else
        fail "$repo: shellcheck findings rose from $before to $after"
    fi
}
check_shell qubes-gui-daemon gui-daemon/qubes-localgroup.sh
if gcc -Wall -Wextra -Werror -fsyntax-only "$SCR/qubes-gui-daemon/screen-layout-handler/watch-screen-layout-changes.c"; then
    ok "qubes-gui-daemon: watch-screen-layout-changes.c compiles with -Wall -Wextra -Werror"
else
    fail "qubes-gui-daemon: watch-screen-layout-changes.c does not compile cleanly"
fi
if "$PYTHON" -m py_compile \
        "$SCR/qubes-desktop-linux-manager/qui/tray/domains.py" \
        "$SCR/qubes-manager/qubesmanager/qube_manager.py" \
        "$SCR/qubes-desktop-linux-common/qubesappmenusext/__init__.py"; then
    ok "changed Python files compile"
else
    fail "changed Python files do not compile"
fi

if [ "$FAILS" -eq 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$FAILS checks failed"
    exit 1
fi
