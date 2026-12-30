#!/usr/bin/env bash
# Checks the patches in this directory.
#
# For each fix, the new test runs against the original code (it must fail) and
# against the patched code (it must pass). Sources come from GitHub unless
# REPOS points to a directory with local clones named like the repositories.
#
# Needs: git, gcc with the X11, dbus-1, libpng and libunistring development
# files, python3 with jinja2, PyYAML and pytest, shellcheck, network access
# for the first run.
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export TMPDIR="$WORK/tmp"
mkdir -p "$TMPDIR"
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_SYSTEM=/dev/null
failed=0

BASE_SALT=e0836d5424d984fa4e3ba69509889efd44bb7dfe
BASE_GUI_DAEMON=04fa479dd3b6aa5e76117cc73a5cbdb287743fc6
BASE_QREXEC=e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770
BASE_GUI_AGENT=da90c4ff73e9db5f6a25971af29737cce039d149
BASE_GUI_COMMON=f8237f662f1b8dd66388bad6616b5764be705a14
BASE_VCHAN_XEN=866285adb87896e3e25d97c5865e3fef1ec73689
BASE_ANACONDA_UPSTREAM=4dff289f11d954babafc8895e2c643f22d841984
BASE_ANACONDA=388f85b243a922c3f3efd08f9a3c0d64f351eedd
BASE_ADDON=60965dbc265fd3cca55f0642051eb110052a6fd6
BASE_BUILDER=2dfa6e104f91eceb8e46bd37ed4d2a80be593f03

log() { printf '%s\n' "$*"; }

AM=(git -c user.name=verify -c user.email=verify@example.invalid am -q --3way)

# usage: clone NAME URL SHA  -> $WORK/NAME
clone() {
    local name=$1 url=$2 sha=$3 src="$2"
    if [ -n "${REPOS:-}" ] && [ -d "$REPOS/$name/.git" ]; then
        src="$REPOS/$name"
    fi
    [ -d "$WORK/$name" ] && return 0
    if [ "$name" = anaconda ] && [ "$src" = "$url" ]; then
        git init -q "$WORK/$name" || return 1
        git -C "$WORK/$name" fetch -q --depth 1 "$url" "$sha" || return 1
    else
        git clone -q --no-checkout "$src" "$WORK/$name" || return 1
    fi
}

# usage: tree NAME SHA LABEL [PATCH...]  -> $WORK/NAME-LABEL
tree() {
    local name=$1 sha=$2 label=$3
    shift 3
    git -C "$WORK/$name" worktree add -q --detach "$WORK/$name-$label" "$sha" || return 1
    if [ $# -gt 0 ]; then
        (cd "$WORK/$name-$label" && "${AM[@]}" "$@") || return 1
    fi
}

# usage: expect fail|pass DESCRIPTION COMMAND...
expect() {
    local want=$1 what=$2 rc
    shift 2
    log "\$ $what"
    "$@" 2>&1 | sed -e "s|$WORK|<work>|g" -e "s|$DIR|<dir>|g" | tail -n "${TAIL:-12}"
    rc=${PIPESTATUS[0]}
    if [ "$want" = fail ] && [ "$rc" -ne 0 ]; then
        log "-> failed as expected (exit $rc)"
    elif [ "$want" = pass ] && [ "$rc" -eq 0 ]; then
        log "-> passed"
    else
        log "-> UNEXPECTED: wanted $want, exit $rc"
        failed=1
    fi
    log
}

# usage: check_tree TREE_DIR KEY  (the tree after the patches is the one in trees.json)
check_tree() {
    local got want
    got="$(git -C "$1" rev-parse 'HEAD^{tree}')"
    want="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]]["commits"][-1]["tree"])' "$DIR/trees.json" "$2")"
    if [ "$got" = "$want" ]; then
        log "tree after the patches matches trees.json: $got"
    else
        log "UNEXPECTED: tree $got, trees.json has $want"
        failed=1
    fi
}

# ------------------------------------------------------------------------ 1
log "===== 1 qubes-mgmt-salt-dom0-virtual-machines: clipboard paste with +text and +image ====="
clone qubes-mgmt-salt-dom0-virtual-machines https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines.git $BASE_SALT
clone qubes-gui-daemon https://github.com/QubesOS/qubes-gui-daemon.git $BASE_GUI_DAEMON
clone qubes-core-qrexec https://github.com/QubesOS/qubes-core-qrexec.git $BASE_QREXEC
tree qubes-mgmt-salt-dom0-virtual-machines $BASE_SALT base
tree qubes-mgmt-salt-dom0-virtual-machines $BASE_SALT fix "$DIR/01a-qubes-mgmt-salt-dom0-virtual-machines-clipboard-paste-arguments.patch"
tree qubes-gui-daemon $BASE_GUI_DAEMON base
tree qubes-core-qrexec $BASE_QREXEC base
check_tree "$WORK/qubes-mgmt-salt-dom0-virtual-machines-fix" 01a
salt_test() {
    PYTHONPATH="$WORK/qubes-core-qrexec-base" python3 "$DIR/test_template_gui_clipboard_policy.py" \
        "$1" "$WORK/qubes-gui-daemon-base"
}
expect fail "test_template_gui_clipboard_policy.py on the original template (qubes-mgmt-salt-dom0-virtual-machines $BASE_SALT)" salt_test "$WORK/qubes-mgmt-salt-dom0-virtual-machines-base"
expect pass "test_template_gui_clipboard_policy.py on the patched template" salt_test "$WORK/qubes-mgmt-salt-dom0-virtual-machines-fix"

# ------------------------------------------------------------------------ 2
log "===== 2 qubes-gui-agent-linux: the reconnect to a restarted gui-daemon ====="
clone qubes-gui-agent-linux https://github.com/QubesOS/qubes-gui-agent-linux.git $BASE_GUI_AGENT
clone qubes-gui-common https://github.com/QubesOS/qubes-gui-common.git $BASE_GUI_COMMON
clone qubes-core-vchan-xen https://github.com/QubesOS/qubes-core-vchan-xen.git $BASE_VCHAN_XEN
tree qubes-gui-common $BASE_GUI_COMMON base
tree qubes-core-vchan-xen $BASE_VCHAN_XEN base
AGENT_PATCHES=(
    "$DIR/02a-qubes-gui-agent-linux-keep-old-clipboard-until-received.patch"
    "$DIR/02b-qubes-gui-agent-linux-resume-main-loop-after-reconnect.patch"
    "$DIR/02c-qubes-gui-agent-linux-replay-windows-oldest-first.patch"
    "$DIR/02d-qubes-gui-agent-linux-check-vchan-server-init.patch"
    "$DIR/02e-qubes-gui-agent-linux-close-status-file-once.patch"
)
tree qubes-gui-agent-linux $BASE_GUI_AGENT base
tree qubes-gui-agent-linux $BASE_GUI_AGENT fix "${AGENT_PATCHES[@]}"
tree qubes-gui-agent-linux $BASE_GUI_AGENT only-a "${AGENT_PATCHES[0]}"
tree qubes-gui-agent-linux $BASE_GUI_AGENT only-b "${AGENT_PATCHES[1]}"
tree qubes-gui-agent-linux $BASE_GUI_AGENT only-c "${AGENT_PATCHES[2]}"
tree qubes-gui-agent-linux $BASE_GUI_AGENT only-d "${AGENT_PATCHES[3]}"
tree qubes-gui-agent-linux $BASE_GUI_AGENT only-e "${AGENT_PATCHES[4]}"
check_tree "$WORK/qubes-gui-agent-linux-fix" 02

agent_test() {
    local t=$1
    gcc -Wall -Wextra -Werror -fsanitize=address,undefined -g -O1 -U_FORTIFY_SOURCE \
        -I"$t/gui-agent" -I"$t/include" -I"$WORK/qubes-core-vchan-xen-base/vchan" \
        -I"$WORK/qubes-gui-common-base/include" \
        $(pkg-config --cflags dbus-1 libpng) \
        "$DIR/test_gui_agent_reconnect.c" "$t/gui-agent/txrx-vchan.c" "$t/gui-agent/list.c" \
        "$t/gui-agent/error.c" "$t/gui-agent/encoding.c" "$t/gui-agent/clipboard-png.c" \
        -Wl,--wrap=open -Wl,--wrap=close \
        -lX11 -lXdamage -lXcomposite -lXcursor -lXfixes -lunistring -lpng \
        -o "$WORK/agent-test-$(basename "$t")" || return 1
    "$WORK/agent-test-$(basename "$t")" 2>&1 | grep -E '^\[(PASS|FAIL)\]|check\(s\) failed|all checks passed'
    return "${PIPESTATUS[0]}"
}
agent_build() {
    local t=$1 f
    for f in vmside.c txrx-vchan.c; do
        (cd "$t/gui-agent" && gcc -O2 -c -I../include -I"$WORK/qubes-core-vchan-xen-base/vchan" \
            -I"$WORK/qubes-gui-common-base/include" $(pkg-config --cflags dbus-1 libpng) \
            -g -Wall -Wextra -Werror -fPIC -Wmissing-prototypes -Wstrict-prototypes \
            -Wold-style-declaration -Wold-style-definition "$f" -o "$WORK/agent-build.o") || return 1
    done
}
TAIL=14 expect fail "test_gui_agent_reconnect.c on the original agent (qubes-gui-agent-linux $BASE_GUI_AGENT)" agent_test "$WORK/qubes-gui-agent-linux-base"
TAIL=14 expect pass "test_gui_agent_reconnect.c on the patched agent" agent_test "$WORK/qubes-gui-agent-linux-fix"
expect pass "vmside.c and txrx-vchan.c build with the Makefile warnings as errors, at -O2" agent_build "$WORK/qubes-gui-agent-linux-fix"
agent_arm() {
    local t=$1 want_pass=$2 want_fail=${3:-} out
    out="$(agent_test "$t")"
    printf '%s\n' "$out" | grep -F "$want_pass" | grep -q PASS || return 1
    [ -z "$want_fail" ] || printf '%s\n' "$out" | grep -F "$want_fail" | grep -q FAIL
}
RECONNECT="agent keeps running after the gui-daemon reconnects"
CLIPBOARD="a clipboard cut short by the restart leaves the old one"
expect pass "with only 02a: '$CLIPBOARD' passes and '$RECONNECT' fails" agent_arm "$WORK/qubes-gui-agent-linux-only-a" "$CLIPBOARD" "$RECONNECT"
expect pass "with only 02b: '$RECONNECT' passes and '$CLIPBOARD' fails" agent_arm "$WORK/qubes-gui-agent-linux-only-b" "$RECONNECT" "$CLIPBOARD"
expect pass "with only 02c: the replay order check passes" agent_arm "$WORK/qubes-gui-agent-linux-only-c" "replay sends a parent window before its dialog" "$RECONNECT"
expect pass "with only 02d: the server init check passes" agent_arm "$WORK/qubes-gui-agent-linux-only-d" "agent exits with an error when the vchan cannot be recreated" "$RECONNECT"
expect pass "with only 02e: the status file check passes" agent_arm "$WORK/qubes-gui-agent-linux-only-e" "status file descriptor is closed once" "$RECONNECT"

# ------------------------------------------------------------------------ 3
log "===== 3a qubes-anaconda: repeated boot options reach the installed system ====="
clone anaconda https://github.com/rhinstaller/anaconda.git $BASE_ANACONDA_UPSTREAM
clone qubes-anaconda https://github.com/QubesOS/qubes-anaconda.git $BASE_ANACONDA
tree qubes-anaconda $BASE_ANACONDA base
tree qubes-anaconda $BASE_ANACONDA fix "$DIR/03a-qubes-anaconda-preserve-repeated-boot-options.patch"
check_tree "$WORK/qubes-anaconda-fix" 03a
queue() {
    local label=$1 qa=$2
    git -C "$WORK/anaconda" worktree add -q --detach "$WORK/anaconda-$label" "$BASE_ANACONDA_UPSTREAM" \
        && (cd "$WORK/anaconda-$label" && "${AM[@]}" "$qa"/00*.patch)
}
queue base "$WORK/qubes-anaconda-base"
queue fix "$WORK/qubes-anaconda-fix"
check_anaconda_tree() {
    local got want
    got="$(git -C "$WORK/anaconda-fix" rev-parse 'HEAD^{tree}')"
    want="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["03a-queue"]["commits"][-1]["tree"])' "$DIR/trees.json")"
    if [ "$got" = "$want" ]; then
        log "Anaconda tree with the patched queue matches trees.json: $got"
    else
        log "UNEXPECTED: tree $got, trees.json has $want"
        failed=1
    fi
}
check_anaconda_tree
expect fail "test_preserve_boot_args.py on Anaconda 41.35 with the original patch queue (qubes-anaconda $BASE_ANACONDA)" python3 "$DIR/test_preserve_boot_args.py" "$WORK/anaconda-base"
expect pass "test_preserve_boot_args.py on Anaconda 41.35 with the patched queue" python3 "$DIR/test_preserve_boot_args.py" "$WORK/anaconda-fix"
kernel_tests() { (cd "$1" && python3 "$DIR/run-kernel-tests.py" 2>&1 | tail -n 4); }
expect pass "upstream tests/unit_tests/pyanaconda_tests/core/test_kernel.py with the patched queue" kernel_tests "$WORK/anaconda-fix"

log "===== 3b qubes-anaconda-addon: volume group of a plain LVM root ====="
clone qubes-anaconda-addon https://github.com/QubesOS/qubes-anaconda-addon.git $BASE_ADDON
tree qubes-anaconda-addon $BASE_ADDON base
tree qubes-anaconda-addon $BASE_ADDON fix "$DIR/03b-qubes-anaconda-addon-volume-group-of-plain-lvm-root.patch"
check_tree "$WORK/qubes-anaconda-addon-fix" 03b
expect fail "test_get_default_tpool.py on the original addon (qubes-anaconda-addon $BASE_ADDON)" python3 "$DIR/test_get_default_tpool.py" "$WORK/qubes-anaconda-addon-base"
expect pass "test_get_default_tpool.py on the patched addon" python3 "$DIR/test_get_default_tpool.py" "$WORK/qubes-anaconda-addon-fix"
expect pass "py_compile of the patched utils.py" python3 -m py_compile "$WORK/qubes-anaconda-addon-fix/org_qubes_os_initial_setup/utils.py"

# ------------------------------------------------------------------------ 4
log "===== 4 qubes-builderv2: update-templates-cache ====="
clone qubes-builderv2 https://github.com/QubesOS/qubes-builderv2.git $BASE_BUILDER
tree qubes-builderv2 $BASE_BUILDER test "$DIR/04b-qubes-builderv2-update-templates-cache-tests.patch"
tree qubes-builderv2 $BASE_BUILDER fix "$DIR/04a-qubes-builderv2-update-templates-cache-prune-every-template.patch" "$DIR/04b-qubes-builderv2-update-templates-cache-tests.patch"
check_tree "$WORK/qubes-builderv2-fix" 04
builder_tests() {
    (cd "$1" && python3 -m pytest -q -p no:cacheprovider tests/test_scripts.py -k update_templates_cache 2>&1 \
        | grep -E '^(FAILED|ERROR) |passed|failed|unmatched single quote')
    return "${PIPESTATUS[0]}"
}
expect fail "new tests in tests/test_scripts.py on the original script (qubes-builderv2 $BASE_BUILDER)" builder_tests "$WORK/qubes-builderv2-test"
expect pass "new tests in tests/test_scripts.py on the patched script" builder_tests "$WORK/qubes-builderv2-fix"
expect pass "shellcheck -x -e SC1117 on the patched script" shellcheck -x -e SC1117 "$WORK/qubes-builderv2-fix/qubesbuilder/plugins/installer/scripts/update-templates-cache"

if [ "$failed" -eq 0 ]; then
    log "ALL CHECKS BEHAVED AS EXPECTED"
else
    log "SOME CHECKS DID NOT BEHAVE AS EXPECTED"
fi
exit "$failed"
