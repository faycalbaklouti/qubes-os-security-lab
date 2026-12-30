#!/usr/bin/env bash
# Checks the patches in this directory.
#
# For each repository the original code is the base commit named below.
# The "before" tree is the base with only the test patches applied, so the
# new tests must fail there. The "after" tree adds the fix patches one by
# one in numbered order, and the tests of each fix must then pass. The
# patch files themselves are what is tested.
# Sources come from GitHub unless REPOS points to a directory with local
# clones named like the repositories. All work happens in a directory
# made under TMPDIR, which is removed at the end.
#
# Needs: git, python3 with the gi module and GTK 3, pip and network access
# (for gbulb, ansible-runner, PyQt6, pytest-qt, qasync and pytest),
# xvfb-run, gcc with libasan and libubsan, pkg-config with the x11, xcb,
# glib, libpng, libnotify, libconfig, xtst and icu-uc development files,
# make, and curl for the check against open pull requests. It also installs
# mypy, which the menu repository runs in its own CI.
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
ORIG_TMP="${TMPDIR:-/tmp}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export TMPDIR="$WORK/tmp"
mkdir -p "$TMPDIR"
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_SYSTEM=/dev/null
export PYTHONDONTWRITEBYTECODE=1
failed=0
checks=0

BASE_GUI_DAEMON=04fa479dd3b6aa5e76117cc73a5cbdb287743fc6
BASE_DLM=29328b587ebcd80ad524d02ff3253600e35747ee
BASE_MENU=2b378998d238015081400da2551c386b561b22a7
BASE_MANAGER=a12e503d527ddbf4d9214bf6b39f5b1d9ec801d9
DEP_VCHAN=866285adb87896e3e25d97c5865e3fef1ec73689
DEP_GUI_COMMON=f8237f662f1b8dd66388bad6616b5764be705a14
DEP_LINUX_UTILS=fc2391371f38e23cd996822fb6950a18a0a311db
DEP_ADMIN_CLIENT=e25f8150ed9631953c43d79fd1939bcd8ce3d510
DEP_QREXEC=e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770

ok() { echo "ok   $*"; checks=$((checks + 1)); }
bad() { echo "FAIL $*"; checks=$((checks + 1)); failed=$((failed + 1)); }
try() { # description command...
    local desc=$1
    shift
    if "$@"; then ok "$desc"; else bad "$desc"; fi
}

fetch() { # name sha dest
    local name=$1 sha=$2 dest=$3
    mkdir -p "$dest"
    if [ -n "${REPOS:-}" ] && [ -d "$REPOS/$name/.git" ]; then
        git -C "$REPOS/$name" archive "$sha" | tar -x -C "$dest"
    else
        git init -q "$WORK/fetch-$name"
        git -C "$WORK/fetch-$name" fetch -q --depth 1 \
            "https://github.com/QubesOS/$name.git" "$sha"
        git -C "$WORK/fetch-$name" archive FETCH_HEAD | tar -x -C "$dest"
        rm -rf "$WORK/fetch-$name"
    fi
}

apply() { # dir patch...
    local dir=$1 p
    shift
    for p in "$@"; do
        git -C "$dir" apply --whitespace=nowarn "$p" || return 1
    done
}

# test patches end in b, d, f, h and fix patches in a, c, e, g
patches() { # kind(fix|test) repository-name
    if [ "$1" = fix ]; then
        ls "$DIR"/[0-9][0-9][aceg]-"$2"-*.patch
    else
        ls "$DIR"/[0-9][0-9][bdfh]-"$2"-*.patch
    fi
}

echo "== environment"
fetch qubes-core-vchan-xen $DEP_VCHAN "$WORK/vchan-xen"
fetch qubes-gui-common $DEP_GUI_COMMON "$WORK/gui-common"
fetch qubes-linux-utils $DEP_LINUX_UTILS "$WORK/linux-utils"
fetch qubes-core-admin-client $DEP_ADMIN_CLIENT "$WORK/admin-client"
fetch qubes-core-qrexec $DEP_QREXEC "$WORK/qrexec"
fetch qubes-desktop-linux-manager $BASE_DLM "$WORK/dlm-base"
PYDEPS="$WORK/py"
{
    pip install -q --disable-pip-version-check --target "$PYDEPS" \
        pytest pytest-qt PyQt6 ansible-runner mypy \
    && pip install -q --disable-pip-version-check --no-deps --target "$PYDEPS" \
        gbulb qasync
} > "$WORK/pip.log" 2>&1 || { cat "$WORK/pip.log"; echo "FAIL pip install"; exit 1; }

# libqubes-pure and a stub libvchan, for the C harnesses of qubes-gui-daemon
ENV="$WORK/env"
mkdir -p "$ENV/include/qubes" "$ENV/lib"
cp -r "$WORK/linux-utils/qrexec-lib" "$ENV/pure-build"
make -s -C "$ENV/pure-build" libqubes-pure.so.0 libqubes-pure.so > "$WORK/pure.log" 2>&1 \
    || { cat "$WORK/pure.log"; echo "FAIL build libqubes-pure"; exit 1; }
cp "$WORK/linux-utils/qrexec-lib/pure.h" "$ENV/include/qubes/pure.h"
cp "$WORK/vchan-xen/vchan/libvchan.h" "$ENV/include/"
cp "$WORK/gui-common/include/"*.h "$ENV/include/"
cat > "$ENV/vchan-stub.c" <<'EOF'
#include <libvchan.h>
libvchan_t *libvchan_client_init(int d, int p) { (void)d; (void)p; return 0; }
void libvchan_close(libvchan_t *c) { (void)c; }
int libvchan_is_open(libvchan_t *c) { (void)c; return 0; }
int libvchan_data_ready(libvchan_t *c) { (void)c; return 0; }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 0; }
int libvchan_fd_for_select(libvchan_t *c) { (void)c; return -1; }
int libvchan_wait(libvchan_t *c) { (void)c; return -1; }
int libvchan_read(libvchan_t *c, void *b, size_t n) { (void)c; (void)b; (void)n; return -1; }
int libvchan_write(libvchan_t *c, const void *b, size_t n) { (void)c; (void)b; (void)n; return -1; }
EOF
gcc -shared -fPIC -I"$ENV/include" -o "$ENV/lib/libvchan-stub.so" "$ENV/vchan-stub.c" \
    || { echo "FAIL build vchan stub"; exit 1; }
cat > "$ENV/vchan-stub.pc" <<EOF
Name: vchan-stub
Description: stub libvchan for tests
Version: 1
Cflags: -I$ENV/include
Libs: -L$ENV/lib -lvchan-stub -Wl,-rpath,$ENV/lib
EOF

# the GtkLayerShell typelib is missing on many hosts, the menu tests need a stand-in
mkdir -p "$WORK/shim"
cat > "$WORK/shim/sitecustomize.py" <<'EOF'
import sys
from unittest import mock

import gi

_require_version = gi.require_version


def require_version(namespace, version):
    if namespace != "GtkLayerShell":
        _require_version(namespace, version)


gi.require_version = require_version
_stub = mock.MagicMock()
sys.modules["gi.repository.GtkLayerShell"] = _stub
import gi.repository

gi.repository.GtkLayerShell = _stub
EOF

# run_test name expected(fail|pass) command...
run_test() {
    local name=$1 want=$2 rc
    shift 2
    "$@" > "$WORK/test.log" 2>&1
    rc=$?
    grep -E '^(FAIL|ERROR|[0-9]+ (passed|failed)|FAILED|OK$|Ran )|passed|failed' "$WORK/test.log" \
        | sed "s#$WORK#\$WORK#g; s#$ORIG_TMP#/tmp#g" | cut -c1-150 | tail -4 | sed 's/^/     /'
    # exit 1 is a failed test, other codes mean that nothing ran properly
    if [ "$want" = fail ] && [ "$rc" -eq 1 ]; then
        ok "$name fails on the original code (exit $rc)"
    elif [ "$want" = pass ] && [ "$rc" -eq 0 ]; then
        ok "$name passes on the patched code"
    else
        bad "$name: exit $rc, expected $want"
        tail -15 "$WORK/test.log" | sed "s#$WORK#\$WORK#g; s#$ORIG_TMP#/tmp#g" | cut -c1-150 | sed 's/^/     | /'
    fi
}

SAN="-fsanitize=address,undefined -fno-sanitize-recover=undefined"
run_gui() { # dir module test-names-separated-by-" or "
    local pattern args=()
    for pattern in ${3// or / }; do args+=(-k "$pattern"); done
    ( cd "$1" && PKG_CONFIG_PATH="$ENV" VCHAN_PKG=vchan-stub \
        CFLAGS="-Wall -Wextra -Werror $SAN -L$ENV/pure-build -Wl,-rpath,$ENV/pure-build" \
        python3 -m unittest discover -s qubesguidaemon/tests -p "$2" "${args[@]}" )
}
PYBASE="$PYDEPS:$WORK/admin-client:$WORK/qrexec"
run_dlm() { # dir path kexpr
    ( cd "$1" && PYTHONPATH="$PYBASE" xvfb-run -a python3 -m pytest -q -W ignore \
        -p no:cacheprovider --basetemp="$WORK/pt-dlm" $2 -k "$3" )
}
run_menu() { # dir path kexpr
    ( cd "$1" && PYTHONPATH="$WORK/shim:$PYBASE:$WORK/dlm-base" xvfb-run -a python3 -m pytest -q -W ignore \
        -p no:cacheprovider --basetemp="$WORK/pt-menu" $2 -k "$3" )
}
run_manager() { # dir path kexpr
    ( cd "$1" && QT_QPA_PLATFORM=offscreen \
        PYTHONPATH="$PYBASE:$WORK/linux-utils/imgconverter:$WORK/dlm-base:$1" xvfb-run -a python3 -m pytest -q -W ignore \
        -p no:cacheprovider --basetemp="$WORK/pt-manager" "$2" -k "$3" )
}

# group name|fix patch number|runner|test path or module|selection
SET_GUI=(
    "01a|run_gui|test_atom_properties.py|test_000 or test_001 or test_002"
    "01c|run_gui|test_atom_properties.py|test_003"
    "02a|run_gui|test_icon_receiver.py|test_001"
)
SET_DLM=(
    "04a|run_dlm|qui/tests/test_device_detach.py|disposable"
    "04c|run_dlm|qui/tests/test_device_detach.py|detach_and_attach_detaches or detach_from_all"
    "05a|run_dlm|qui/tests/test_devices_tray_state.py|two_classes"
    "06a|run_dlm|qui/tests/test_devices_tray_state.py|internal"
    "07a|run_dlm|qui/tests/test_devices_tray_state.py|microphone"
    "08a|run_dlm|qui/tests/test_domains_pause.py|halted"
    "08c|run_dlm|qui/tests/test_domains_pause.py|tooltip"
    "09a|run_dlm|qui/updater/tests/test_progress_page_cancel.py|canceled"
    "10a|run_dlm|qui/tests/test_clipboard_widget.py|size"
    "10c|run_dlm|qui/tests/test_clipboard_widget.py|label"
    "11a|run_dlm|qubes_config/tests/test_memory_settings.py|missing_from"
    "11c|run_dlm|qubes_config/tests/test_memory_settings.py|saved_memory"
    "11e|run_dlm|qubes_config/tests/test_update_proxy_state.py|without_whonix"
    "11g|run_dlm|qubes_config/tests/test_update_proxy_state.py|saved_update"
)
SET_MENU=(
    "12a|run_menu|qubes_menu/tests/test_app_page_sort.py|sorted or sort"
    "12c|run_menu|qubes_menu/tests/test_appmenu_size.py|taller"
    "12e|run_menu|qubes_menu/tests/test_recent_apps.py|recent"
    "12g|run_menu|qubes_menu/tests/test_vm_removal.py|removed"
)
SET_MANAGER=(
    "13a|run_manager|qubesmanager/tests/test_templates.py|test_00"
    "13c|run_manager|qubesmanager/tests/test_templates.py|test_01"
)

check_repo() { # name base groups-array-name
    local name=$1 base=$2 arr=$3[@] entry id runner path sel
    local before="$WORK/$name-before" after="$WORK/$name-after"
    echo "== $name"
    fetch "$name" "$base" "$before"
    cp -a "$before" "$after"
    # git apply needs a repository to work outside of one
    git -C "$before" init -q
    git -C "$after" init -q
    try "$name: the test patches apply to the base commit" \
        apply "$before" $(patches test "$name")
    try "$name: the test patches apply to the base commit (second tree)" \
        apply "$after" $(patches test "$name")
    if [ "$name" = qubes-manager ]; then
        for ui in "$before"/ui/*.ui; do
            b=$(basename "$ui" .ui)
            for t in "$before" "$after"; do
                PYTHONPATH="$PYDEPS" python3 -m PyQt6.uic.pyuic -o "$t/qubesmanager/ui_$b.py" "$ui"
            done
        done
        : > "$before/qubesmanager/resources.py"
        : > "$after/qubesmanager/resources.py"
    fi
    for entry in "${!arr}"; do
        IFS='|' read -r id runner path sel <<< "$entry"
        # fix patches up to and including this one, each applied once
        local p bn
        for p in $(patches fix "$name"); do
            bn=$(basename "$p")
            [[ "${bn:0:3}" > "$id" ]] && break
            if [ ! -e "$WORK/$name-applied-$bn" ]; then
                try "$name: ${bn%.patch} applies after the earlier fixes" apply "$after" "$p"
                : > "$WORK/$name-applied-$bn"
            fi
        done
        run_test "$id test ($path)" fail "$runner" "$before" "$path" "$sel"
        run_test "$id test ($path)" pass "$runner" "$after" "$path" "$sel"
    done
}

check_repo qubes-gui-daemon $BASE_GUI_DAEMON SET_GUI
check_repo qubes-desktop-linux-manager $BASE_DLM SET_DLM
check_repo qubes-desktop-linux-menu $BASE_MENU SET_MENU
check_repo qubes-manager $BASE_MANAGER SET_MANAGER

echo "== whole test suites after all patches"
run_test "qubes-gui-daemon new tests" pass run_gui "$WORK/qubes-gui-daemon-after" 'test_[ai]*.py' ''
run_test "qubes-desktop-linux-manager tests" pass run_dlm "$WORK/qubes-desktop-linux-manager-after" "qui qubes_config" ''
# test_appmenu.py fails the same way on the base commit when GtkLayerShell
# is replaced by the stand-in, so it is left out
run_test "qubes-desktop-linux-menu tests" pass run_menu "$WORK/qubes-desktop-linux-menu-after" \
    "qubes_menu/tests --ignore=qubes_menu/tests/test_appmenu.py" ''
run_test "qubes-manager new tests" pass run_manager "$WORK/qubes-manager-after" "qubesmanager/tests/test_templates.py" ''

echo "== black"
for spec in "qubes-gui-daemon:80:qubesguidaemon" "qubes-desktop-linux-manager:88:qui qubes_config" "qubes-desktop-linux-menu:80:qubes_menu"; do
    IFS=: read -r name width paths <<< "$spec"
    (cd "$WORK/$name-after" && PYTHONPATH="$PYDEPS" python3 -m black --version > /dev/null 2>&1) || continue
    try "black -l$width leaves the changed files of $name alone" \
        bash -c "cd '$WORK/$name-after' && python3 -m black -q -l$width --check $paths"
done

echo "== mypy"
# the menu repository runs mypy over qubes_menu, tests included, in its CI
try "mypy exits 0 on qubes-desktop-linux-menu after all patches" \
    bash -c "cd '$WORK/qubes-desktop-linux-menu-after' && PYTHONPATH='$PYDEPS' python3 -m mypy --cache-dir '$WORK/mypy-cache'"

echo "== open pull requests"
# the patches must apply on top of the pull requests that are open now
pr_check() { # repo number...
    local name=$1 n tree="$WORK/$1-after-pr"
    shift
    cp -a "$WORK/$name-after" "$tree"
    for n in "$@"; do
        curl -fsSL -o "$WORK/$name-$n.diff" "https://github.com/QubesOS/$name/pull/$n.diff" \
            || { bad "$name#$n could not be downloaded"; return; }
        try "$name#$n applies together with the patches" \
            git -C "$tree" apply --whitespace=nowarn "$WORK/$name-$n.diff"
    done
}
if command -v curl > /dev/null; then
    pr_check qubes-gui-daemon 198 199 200 201 208 209
    pr_check qubes-desktop-linux-manager 365 366 368
    pr_check qubes-manager 484
fi

echo "== summary: $checks checks, $failed failed"
[ "$failed" -eq 0 ]
