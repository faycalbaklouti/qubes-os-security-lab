#!/bin/bash
# Runs every check of this bundle before and after the patches. The exit status
# is 0 only when each "before" run fails and each "after" run passes.
#
# "before" is the base commit of trees.json. "after" is the base with every
# patch of patches/<repository>/, applied with git am. The tree of each result
# is compared with trees.json. Two kinds of checks run:
#
#   unit tests   the tests of the patches, run on the base with only the test
#                patches (they must fail) and on the patched tree (they must
#                pass)
#   harnesses    the programs in harnesses/, which load the real code of
#                several repositories together and check the behavior across
#                them, on the base and on the patched trees
#
# The checkouts are only read: each run uses a shared clone in a scratch
# directory that is removed at the end.
#
# REPOS_SEARCH_PATH  directories that hold checkouts of the repositories of
#                    trees.json, separated by colons. A repository is taken
#                    from the first directory that has it (default:
#                    REPOS_ROOT, else the directory repos in the current
#                    directory).
# VERIFY_TMP         directory for the scratch files, must allow running
#                    programs, is created when missing and removed again when
#                    it was created here (default: TMPDIR, else /tmp)
# EXTRA_PYTHONPATH   directories added at the end of PYTHONPATH, for Python
#                    modules the system does not have. When ansible_runner
#                    is missing there, a minimal stub is used for the
#                    Global Config tests.
#
# Needs: git, xvfb-run, python3 with PyGObject (Gtk 3), lxml, jinja2, pytest
# and libvirt bindings. The other Python modules are read from the checkouts.
exec < /dev/null
DIR="$(cd "$(dirname "$0")" && pwd)"
IFS=: read -r -a SEARCH <<< "${REPOS_SEARCH_PATH:-${REPOS_ROOT:-./repos}}"
for i in "${!SEARCH[@]}"; do
    SEARCH[i]="$(cd "${SEARCH[i]}" 2>/dev/null && pwd || echo "${SEARCH[i]}")"
done
cd "$DIR" || exit 1
WORK=""
CREATED_TMP=""
cleanup() {
    [ -z "$WORK" ] || rm -rf "$WORK"
    [ -z "$CREATED_TMP" ] || rmdir "$CREATED_TMP" 2>/dev/null
}
trap cleanup EXIT
if [ -n "$VERIFY_TMP" ]; then
    [ -d "$VERIFY_TMP" ] || CREATED_TMP="$VERIFY_TMP"
    mkdir -p "$VERIFY_TMP" || exit 1
fi
WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/verifyXXXXXXXXXX")" || exit 1
export TMPDIR="$WORK/tmp"
mkdir "$TMPDIR" || exit 1
chmod 755 "$WORK" "$TMPDIR"
export PYTHONDONTWRITEBYTECODE=1 NO_COLOR=1
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
MISMATCHES=0

json() { python3 -c "import json,sys; d=json.load(open('$DIR/trees.json')); $1"; }
base_of() { json "print(d['$1']['base_commit'])"; }
head_tree_of() { json "print(d['$1']['head_tree'])"; }
patches_of() { json "
for c in d['$1']['commits']:
    if '$2' == 'all' or c['kind'] == '$2':
        print('$DIR/' + c['patch'])"; }
section() { printf '\n######## %s\n' "$*"; }

# repo_path REPO: the first checkout of REPO in the search path
repo_path() {
    local root
    for root in "${SEARCH[@]}"; do
        [ -e "$root/$1/.git" ] || continue
        echo "$root/$1"
        return 0
    done
    echo "no checkout of $1 in ${SEARCH[*]}" >&2
    return 1
}

# checkout REPO NAME KIND: shared clone at the base commit with the patches of
# KIND on top (none, test or all)
checkout() {
    local repo="$1" name="$2" p src
    src="$(repo_path "$repo")" || exit 1
    git clone -q --shared --no-checkout "$src" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" || exit 1
    [ "$3" = none ] && return 0
    for p in $(patches_of "$repo" "$3"); do
        git -C "$WORK/$name" "${GIT_ID[@]}" am -q --whitespace=nowarn "$p" || { echo "cannot apply $p"; exit 1; }
    done
}

tree_check() {
    local got want
    got="$(git -C "$WORK/$2" rev-parse 'HEAD^{tree}')"
    want="$(head_tree_of "$1")"
    if [ "$got" = "$want" ]; then echo "$1: tree $got matches trees.json"; else
        echo "$1: tree $got, trees.json has $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}

# expect fail|pass LABEL COMMAND...
# fail means exit status 1, a failed assertion; 2 to 4 are collection or import errors
expect() {
    local want="$1" label="$2" rc
    shift 2
    "$@"
    rc=$?
    if { [ "$want" = pass ] && [ "$rc" -eq 0 ]; } || { [ "$want" = fail ] && [ "$rc" -eq 1 ]; }; then
        echo ">>> $label: exit status $rc, as expected ($want)"
    else
        echo ">>> $label: exit status $rc, expected $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}

# show: keeps the result lines of a run and hides the scratch directory
show() {
    sed -e "s|$DIR/||g" -e "s|$WORK|<scratch>|g" \
        | grep -E '(ImportError|ModuleNotFoundError|^ok: |^FAIL: |^VERDICT|^saved: |^Ran |^OK|^FAILED|passed|failed|^[0-9]+ (passed|failed))' \
        | cut -c1-200 | sed 's/^/    /'
}

PYPATH_EXTRA="${EXTRA_PYTHONPATH:+:$EXTRA_PYTHONPATH}"
if ! PYTHONPATH="${EXTRA_PYTHONPATH}" python3 -c 'import ansible_runner' 2> /dev/null; then
    mkdir "$WORK/pydeps"
    printf '%s\n' '"""Minimal stand-in for ansible_runner, only imported by the tests."""' \
        'def run(*args, **kwargs):' '    raise RuntimeError("ansible_runner stub")' > "$WORK/pydeps/ansible_runner.py"
    PYPATH_EXTRA="$PYPATH_EXTRA:$WORK/pydeps"
fi

# unit REPO TREE: the tests of the patches in TREE
unit() {
    local out rc t="$WORK/$2" admin="$WORK/qubes-core-admin-before" qrexec="$WORK/core-qrexec-ctx" client="$WORK/admin-client-ctx"
    case "$1" in
    qubes-gui-daemon)
        out="$(cd "$t" && PYTHONPATH="$t:$admin:$qrexec" python3 -m unittest discover -s qubesguidaemon/tests 2>&1)"
        rc=$?
        ;;
    qubes-app-linux-usb-proxy)
        out="$(cd "$t" && PYTHONPATH="$t:$admin:$qrexec" python3 -m unittest qubesusbproxy.tests.TC_30_USBProxy_core3 2>&1)"
        rc=$?
        ;;
    qubes-core-admin)
        mkdir -p "$WORK/egg-$2"
        (cd "$t" && python3 setup.py -q egg_info --egg-base "$WORK/egg-$2" > /dev/null 2>&1)
        out="$(cd "$t" && PYTHONPATH="$qrexec:$WORK/egg-$2:test-packages:." python3 -m pytest -p no:cacheprovider -q \
            qubes/tests/ext_core_features.py qubes/tests/ext_windows.py qubes/tests/vm/qubesvm.py \
            -k 'bootmode or default_user or notify_tools' 2>&1)"
        rc=$?
        ;;
    qubes-desktop-linux-manager)
        out="$(cd "$t" && PYTHONPATH="$client:$qrexec$PYPATH_EXTRA" xvfb-run -a python3 -m pytest -p no:cacheprovider -q \
            qubes_config/tests/test_update_handler.py -k update_proxy 2>&1)"
        rc=$?
        ;;
    esac
    printf '%s\n' "$out" | show
    return "$rc"
}

# harness FILE TREE-CORE-ADMIN TREE-GUI-DAEMON TREE-DLM TREE-USB: one run of a harness
harness() {
    local out rc="$1"
    out="$(cd "$DIR/harnesses" && \
        CORE_ADMIN="$WORK/$2" GUI_DAEMON="$WORK/$3" DESKTOP_LINUX_MANAGER="$WORK/$4" USB_PROXY="$WORK/$5" \
        CORE_QREXEC="$WORK/core-qrexec-ctx" CORE_ADMIN_CLIENT="$WORK/admin-client-ctx" CORE_AGENT_LINUX="$WORK/agent-ctx" \
        PYTHONPATH="$WORK/core-qrexec-ctx$PYPATH_EXTRA" timeout 600 python3 "$1" 2>&1)"
    rc=$?
    printf '%s\n' "$out" | show
    return "$rc"
}

section "context repositories"
checkout qubes-core-qrexec core-qrexec-ctx none
checkout qubes-core-admin-client admin-client-ctx none
checkout qubes-core-agent-linux agent-ctx none
for r in qubes-core-qrexec qubes-core-admin-client qubes-core-agent-linux; do
    echo "$r: $(base_of "$r")"
done

for r in qubes-gui-daemon qubes-desktop-linux-manager qubes-core-admin qubes-app-linux-usb-proxy; do
    checkout "$r" "$r-before" none
    checkout "$r" "$r-tests" test
    checkout "$r" "$r-after" all
done

section "trees"
for r in qubes-gui-daemon qubes-desktop-linux-manager qubes-core-admin qubes-app-linux-usb-proxy; do
    tree_check "$r" "$r-after"
done

for r in qubes-gui-daemon qubes-desktop-linux-manager qubes-core-admin qubes-app-linux-usb-proxy; do
    section "$r unit tests"
    expect fail "$r tests without the fix" unit "$r" "$r-tests"
    expect pass "$r tests with the fix" unit "$r" "$r-after"
done

for h in h01_mic_supported_rpc.py h02_global_config_updates.py h04_boot_mode_default_user.py \
    h06_usb_port_name.py h07_windows_os_feature.py; do
    section "harness $h"
    expect fail "$h before" harness "$h" qubes-core-admin-before qubes-gui-daemon-before qubes-desktop-linux-manager-before qubes-app-linux-usb-proxy-before
    expect pass "$h after" harness "$h" qubes-core-admin-after qubes-gui-daemon-after qubes-desktop-linux-manager-after qubes-app-linux-usb-proxy-after
done

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
