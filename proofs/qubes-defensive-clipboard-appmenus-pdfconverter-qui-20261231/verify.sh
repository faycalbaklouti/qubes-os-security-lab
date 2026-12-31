#!/bin/bash
# Check every patch before and after the fix.
#
# Usage: REPOS_SEARCH_PATH=/path/one:/path/two ./verify.sh
#
# REPOS_SEARCH_PATH (default ./repos) is a colon separated list of directories
# that hold git checkouts of the patched repositories and of the repositories
# that the tests import: qubes-core-admin, qubes-core-admin-client,
# qubes-core-qrexec, qubes-linux-utils and qubes-gui-common. The "before" tree
# is the base commit from trees.json plus the test patches, the "after" tree
# adds the fixes. A check that must fail before the fix has to exit with 1, a
# check after it with 0. VERIFY_TMP names the directory for scratch files.
#
# Needs git, bash, gcc with libX11 headers, xvfb-run, and Python with pytest,
# PyGObject with Gtk 3, pyxdg and lxml. The GUI tests also import gbulb, which
# is installed into the scratch directory with pip when it is missing, so the
# first run needs network access.
set -u

here=$(cd "$(dirname "$0")" && pwd)
status=0
[ -n "${VERIFY_TMP:-}" ] && { mkdir -p "$VERIFY_TMP" || exit 2; }
work=$(mktemp -d ${VERIFY_TMP:+-p "$VERIFY_TMP"}) || exit 2
[ -n "$work" ] || exit 2
trap 'rm -rf "$work"' EXIT
export PYTHONDONTWRITEBYTECODE=1 HOME="$work/home" TMPDIR="$work/tmp"
mkdir -p "$HOME" "$TMPDIR"

find_repo() { # name
    local dir
    local IFS=:
    for dir in ${REPOS_SEARCH_PATH:-./repos}; do
        if [ -d "$dir/$1/.git" ] || [ -f "$dir/$1/.git" ]; then
            (cd "$dir/$1" && pwd)
            return 0
        fi
    done
    echo "cannot find a checkout of $1 in ${REPOS_SEARCH_PATH:-./repos}" >&2
    exit 2
}

trees_field() { # repo field
    python3 -c 'import json, sys
for tree in json.load(open(sys.argv[1])):
    if tree["repo"].endswith("/" + sys.argv[2]):
        print(tree[sys.argv[3]])' "$here/trees.json" "$1" "$2"
}

patched="qubes-gui-agent-linux qubes-gui-daemon qubes-desktop-linux-common
    qubes-desktop-linux-menu qubes-desktop-linux-manager
    qubes-app-linux-pdf-converter"

# The patches rebuild the exact trees that trees.json lists.
for repo in $patched; do
    src=$(find_repo "$repo")
    mkdir -p "$work/am/$repo"
    git -C "$src" archive "$(trees_field "$repo" base_commit)" |
        tar -x -C "$work/am/$repo"
    (
        cd "$work/am/$repo" &&
        git init -q &&
        git add -Af &&
        git -c user.name=base -c user.email=base@example.org commit -q -m base &&
        git -c user.name=am -c user.email=am@example.org am -q \
            "$here/patches/$repo/"*.patch
    ) >"$work/am.txt" 2>&1 || { cat "$work/am.txt"; status=1; }
    got=$(git -C "$work/am/$repo" rev-parse 'HEAD^{tree}')
    want=$(trees_field "$repo" head_tree)
    echo "== git am: $repo tree $got, expected $want"
    [ "$got" = "$want" ] || { echo "UNEXPECTED tree for $repo"; status=1; }
done

# a test patch changes only files of the tests
is_test_patch() { # patch
    ! grep '^diff --git ' "$1" |
        grep -qvE ' b/(.*/)?(tests?/|tests\.py|test_[^/]*\.py)'
}

prepare() { # arm
    local arm=$1 repo patch name
    for repo in $patched; do
        mkdir -p "$work/$arm/$repo"
        git -C "$(find_repo "$repo")" archive \
            "$(trees_field "$repo" base_commit)" |
            tar -x -C "$work/$arm/$repo"
        for patch in "$here/patches/$repo/"*.patch; do
            name=$(basename "$patch")
            is_test_patch "$patch" || [ "$arm" = after ] || continue
            (cd "$work/$arm/$repo" && git apply --whitespace=nowarn "$patch") ||
                { echo "cannot apply $name to $arm"; exit 2; }
        done
    done
}

# Repositories that the tests only import
for repo in qubes-core-admin qubes-core-admin-client qubes-core-qrexec \
        qubes-linux-utils qubes-gui-common; do
    mkdir -p "$work/support/$repo"
    git -C "$(find_repo "$repo")" archive HEAD | tar -x -C "$work/support/$repo"
done
support=$work/support

if ! python3 -c 'import gbulb' 2>/dev/null &&
        ! python3 -c 'from gi.events import GLibEventLoopPolicy' 2>/dev/null; then
    pip install -q --no-deps --target "$work/deps" gbulb >/dev/null 2>&1 ||
        { echo "cannot install gbulb"; exit 2; }
    export PYTHONPATH="$work/deps"
fi
PYTHONPATH_BASE=${PYTHONPATH:-}

expect() { # arm expected-rc description command...
    local arm=$1 want=$2 what=$3 rc
    shift 3
    (cd "$work/$arm" && "$@") >"$work/out.txt" 2>&1
    rc=$?
    echo "== $arm: $what (exit $rc, expected $want)"
    tr -d '\000' <"$work/out.txt" |
        sed -e "s#$work/$arm#TREE#g" -e "s#$work#TMP#g" |
        grep -E '^(ok|FAILED|FAIL|ERROR|OK|Ran|[0-9]+ (passed|failed)|=+ .*(passed|failed))' |
        head -12
    if [ "$rc" -ne "$want" ]; then
        echo "UNEXPECTED exit code $rc for: $what"
        status=1
    fi
    if [ "$want" -eq 1 ] &&
            grep -qE '_FailedTest|not found:|ModuleNotFoundError|ImportError' "$work/out.txt"; then
        echo "UNEXPECTED reason for the failure of: $what"
        status=1
    fi
}

# run a test command in a tree of a patched repository
in_tree() { # repo pythonpath-dirs... -- command...
    local repo=$1
    shift
    local path=$PYTHONPATH_BASE
    while [ "$1" != -- ]; do
        path="$path:$1"
        shift
    done
    shift
    cd "$repo" && PYTHONPATH=$path "$@"
}

prepare before
prepare after

for arm in before after; do
    if [ "$arm" = before ]; then want=1; else want=0; fi

    expect $arm $want "qubes-gui-agent-linux: selection that cannot be converted" \
        "$here/harnesses/gui_agent_selection.sh" \
        "$work/$arm/qubes-gui-agent-linux"

    expect $arm $want "qubes-gui-daemon: size of a pasted clipboard image" \
        "$here/harnesses/gui_daemon_clipboard.sh" \
        "$work/$arm/qubes-gui-daemon" "$support/qubes-gui-common/include"
    expect $arm $want "qubes-gui-daemon: mic config of a stopped qube" \
        in_tree qubes-gui-daemon "$support/qubes-core-admin" . -- \
        python3 -m unittest \
        qubesguidaemon.tests.test_mic.TestAudioInputRequest.test_011_shutdown_removes_config

    expect $arm $want "qubes-desktop-linux-common: name too long for a file" \
        in_tree qubes-desktop-linux-common \
        "$support/qubes-core-admin-client" "$support/qubes-linux-utils/imgconverter" -- \
        python3 -m unittest \
        qubesappmenus.tests.TC_00_Appmenus.test_101_get_appmenus_long_name

    expect $arm $want "qubes-desktop-linux-menu: legacy launcher and bad Exec" \
        in_tree qubes-desktop-linux-menu \
        "$support/qubes-core-admin-client" "$work/$arm/qubes-desktop-linux-manager" \
        "$support/qubes-core-qrexec" -- \
        xvfb-run -a python3 -m pytest -q -p no:cacheprovider \
        qubes_menu/tests/test_desktop_file_manager.py::test_legacy_command_for_other_vm \
        qubes_menu/tests/test_desktop_file_manager.py::test_unparsable_exec

    manager=("$support/qubes-core-admin-client" "$support/qubes-core-qrexec" .)
    expect $arm $want "qubes-desktop-linux-manager: error dialog text" \
        in_tree qubes-desktop-linux-manager "${manager[@]}" -- \
        xvfb-run -a python3 -m pytest -q -p no:cacheprovider \
        qui/tests/test_domains.py::test_error_dialog_shows_text_literally \
        qui/tests/test_domains.py::test_shutdown_error_shows_exception_literally
    expect $arm $want "qubes-desktop-linux-manager: devices of one port" \
        in_tree qubes-desktop-linux-manager "${manager[@]}" -- \
        xvfb-run -a python3 -m pytest -q -p no:cacheprovider \
        qui/tests/test_device_widget.py::test_device_detached_keeps_other_device_class \
        qui/tests/test_device_widget.py::test_device_removed_keeps_other_device_class

    expect $arm $want "qubes-app-linux-pdf-converter: no newline and OCR page" \
        in_tree qubes-app-linux-pdf-converter . -- \
        python3 -m unittest \
        qubespdfconverter.tests.test_password.TC_ServerBackwardCompat.test_file_without_newline_is_converted \
        qubespdfconverter.tests.test_client.TC_ClientCancel.test_005_failed_ocr_page_does_not_close_previous_page
done

# The tests of the touched modules still pass after the fixes.
arm=after
expect after 0 "qubes-gui-daemon: all unit tests" \
    in_tree qubes-gui-daemon "$support/qubes-core-admin" . -- \
    python3 -m unittest discover -s qubesguidaemon/tests
expect after 0 "qubes-desktop-linux-common: all unit tests" \
    in_tree qubes-desktop-linux-common \
    "$support/qubes-core-admin-client" "$support/qubes-linux-utils/imgconverter" -- \
    python3 -m unittest qubesappmenus.tests
expect after 0 "qubes-desktop-linux-menu: desktop file manager tests" \
    in_tree qubes-desktop-linux-menu \
    "$support/qubes-core-admin-client" "$work/after/qubes-desktop-linux-manager" \
    "$support/qubes-core-qrexec" -- \
    xvfb-run -a python3 -m pytest -q -p no:cacheprovider \
    qubes_menu/tests/test_desktop_file_manager.py
expect after 0 "qubes-desktop-linux-manager: domains and devices tests" \
    in_tree qubes-desktop-linux-manager "${manager[@]}" -- \
    xvfb-run -a python3 -m pytest -q -p no:cacheprovider \
    qui/tests/test_domains.py qui/tests/test_device_widget.py \
    qui/tests/test_devices.py
expect after 0 "qubes-app-linux-pdf-converter: unit tests without root only cases" \
    in_tree qubes-app-linux-pdf-converter . -- \
    python3 -m unittest \
    qubespdfconverter.tests.test_password \
    qubespdfconverter.tests.test_file_client \
    qubespdfconverter.tests.test_client.TC_ClientCancel \
    qubespdfconverter.tests.test_client.TC_OutputHeader \
    qubespdfconverter.tests.test_client.TC_OcrLang \
    qubespdfconverter.tests.test_client.TC_OcrConfig \
    qubespdfconverter.tests.test_client.TC_ValidatePaths

if [ "$status" -eq 0 ]; then
    echo "ALL CHECKS AS EXPECTED"
fi
exit "$status"
