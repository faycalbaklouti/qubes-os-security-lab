#!/bin/bash
# Runs every check of this bundle before and after the fixes. The exit status is
# 0 only when each "before" run fails and each "after" run passes.
#
# "before" is the base commit of trees.json, "after" the base with every patch.
# None of the seven repositories has a test suite that covers these changes, so
# the checks are the programs in harnesses/. They run the real source files of
# each repository: C files are built with AddressSanitizer and UBSan against
# small stand-ins for the kernel, qrexec and V4L2, shell scripts run against
# stand-ins for sysfs and the TPM tools, and the Python code of qubes-fwupd runs
# against a real fwupd source tree with the patches of the spec (RPM) and of
# debian/patches/series (Debian) applied.
#
# The checkouts in REPOS_DIR are only read: each run uses a shared clone in a
# scratch directory that is removed at the end.
#
# REPOS_DIR      directory with the checkouts qubes-fwupd, qubes-linux-kernel,
#                qubes-dummy-psu, qubes-dummy-backlight, v4l2loopback,
#                qubes-vmm-xen-guest and qubes-trousers-changer, each with the
#                base commit of trees.json (default: REPOS_ROOT, else ../repos
#                next to this bundle). A repository is also found in the
#                qubes-linux-kernel checkout (a submodule) and in a "repos"
#                directory next to REPOS_DIR.
# FWUPD_TARBALL  fwupd-2.0.16.tar.xz (default: ../dl next to this bundle when it
#                has the file, else downloaded from github.com)
# VERIFY_TMP     directory for the scratch files, created if missing, must allow
#                running programs (default: TMPDIR, else /tmp)
#
# Needs: git, patch, gcc with AddressSanitizer and UBSan, json-c headers,
# python3, openssl, dash, shellcheck, awk, curl (only without FWUPD_TARBALL).
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-${REPOS_ROOT:-$(cd "$DIR/../repos" 2>/dev/null && pwd || echo /path/to/repos)}}"
FWUPD_VERSION=2.0.16
FWUPD_SHA256=79cce6b61d9ea531de0ef3b13e7f2682c699901b11f410b2ed91192618e1620e

if [ -n "${VERIFY_TMP:-}" ] && [ ! -d "$VERIFY_TMP" ]; then
    mkdir -p "$VERIFY_TMP" || exit 1
    CREATED_TMP=1
fi
WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/verifyXXXXXXXXXX")" || exit 1

main() {
export TMPDIR="$WORK/tmp"
mkdir "$TMPDIR" || exit 1
export PYTHONDONTWRITEBYTECODE=1 PYTHONWARNINGS=ignore
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
MISMATCHES=0
trap 'rm -rf "$WORK"; [ -z "${CREATED_TMP:-}" ] || rmdir "$VERIFY_TMP"' EXIT

json() { python3 -c "import json,sys; d=json.load(open('$DIR/trees.json')); $1"; }
base_of() { json "print(d['$1']['base_commit'])"; }
tip_tree_of() { json "print(d['$1']['tip_tree'])"; }
patches_of() { json "
for c in d['$1']['commits']: print('$DIR/' + c['patch'])"; }
section() { printf '\n######## %s\n' "$*"; }

# repo_path REPO: the checkout in REPOS_DIR, in the qubes-linux-kernel submodules or in a repos directory next to REPOS_DIR
repo_path() {
    local c
    for c in "$REPOS_DIR/$1" "$REPOS_DIR/qubes-linux-kernel/$1" \
        "$(dirname "$REPOS_DIR")/repos/$1" "$(dirname "$REPOS_DIR")/repos/qubes-linux-kernel/$1"; do
        if [ -e "$c/.git" ]; then echo "$c"; return 0; fi
    done
    echo "no checkout of $1 in $REPOS_DIR"
    return 1
}
# checkout REPO NAME after|before: shared clone at the base, with the patches for "after"
checkout() {
    local repo="$1" name="$2" p src
    src="$(repo_path "$repo")" || { echo "$src"; exit 1; }
    git clone -q --shared --no-checkout "$src" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" || exit 1
    [ "$3" = after ] || return 0
    for p in $(patches_of "$repo"); do
        git -C "$WORK/$name" "${GIT_ID[@]}" am -q --whitespace=nowarn "$p" || { echo "cannot apply $p"; exit 1; }
    done
}
tree_check() {
    local got want
    got="$(git -C "$WORK/$2" rev-parse 'HEAD^{tree}')"
    want="$(tip_tree_of "$1")"
    if [ "$got" = "$want" ]; then echo "$1: tree $got matches trees.json"; else
        echo "$1: tree $got, trees.json has $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# expect fail|pass LABEL COMMAND...
expect() {
    local want="$1" label="$2" rc
    shift 2
    "$@"
    rc=$?
    if { [ "$want" = pass ] && [ "$rc" -eq 0 ]; } || { [ "$want" = fail ] && [ "$rc" -ne 0 ]; }; then
        echo ">>> $label: exit status $rc, as expected ($want)"
    else
        echo ">>> $label: exit status $rc, expected $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# check REPO RUNNER: before and after runs of one repository
check() {
    local repo="$1" runner="$2"
    section "$repo"
    checkout "$repo" "$repo-before" before
    checkout "$repo" "$repo-after" after
    tree_check "$repo" "$repo-after"
    expect fail "$repo before" "$runner" "$repo-before"
    expect pass "$repo after" "$runner" "$repo-after"
}
# run_each BINARY: every test of a harness program, each in its own process
run_each() {
    local bin="$1" rc=0 t r
    for t in $("$bin" --list); do
        r="$(ASAN_OPTIONS=detect_leaks=$([ "$t" = no_leak ] && echo 1 || echo 0) "$bin" "$t" 2>&1 \
            | grep -E '^(ok|FAIL|==[0-9]+==ERROR)' | head -1 | sed -E 's/^==[0-9]+==//; s/ (on|at) (unknown )?address.*//')"
        if [ "$r" = ok ]; then echo "    $t: ok"; else echo "    $t: ${r:-crash}"; rc=1; fi
    done
    return $rc
}
# build_c OUTPUT GCC-ARGS...: output of the compiler is shown only on failure
build_c() {
    local out="$1"
    shift
    gcc -g -O1 -Wall -Wextra -Werror -Wno-unused-parameter -Wno-error=address \
        -fsanitize=address,undefined -fno-omit-frame-pointer "$@" -o "$out" 2> "$out.log" \
        || { sed 's/^/    /' "$out.log"; return 1; }
}
# Function shellcheck_not_worse BEFORE-DIR AFTER-DIR FILE...: syntax is fine and shellcheck has nothing new
shellcheck_not_worse() {
    local before="$1" after="$2" f nb na rc=0
    shift 2
    for f in "$@"; do
        bash -n "$WORK/$after/$f" || rc=1
        nb="$(shellcheck -f gcc "$WORK/$before/$f" 2>/dev/null | grep -c .)"
        na="$(shellcheck -f gcc "$WORK/$after/$f" 2>/dev/null | grep -c .)"
        echo "    $f: shellcheck $nb finding(s) before, $na after"
        [ "$na" -le "$nb" ] || rc=1
    done
    return $rc
}

######## qubes-fwupd
# fwupd_trees: the upstream release with the patches of the spec (dom0) and of the Debian series (VM)
fwupd_tree() { # NAME CHECKOUT spec|series
    local name="$1" co="$WORK/$2" p list d="$WORK/$1"
    mkdir "$d"
    tar xf "$WORK/fwupd.tar.xz" -C "$d" --strip-components=1 || return 1
    if [ "$3" = spec ]; then
        list="$(sed -n 's/^Patch[0-9]*: *//p' "$co/fwupd.spec.in")"
        for p in $list; do patch -d "$d" -p1 -s --no-backup-if-mismatch < "$co/$p" || { echo "cannot apply $p"; return 1; }; done
    else
        list="$(cat "$co/debian-pkg/debian/patches/series")"
        for p in $list; do patch -d "$d" -p1 -s --no-backup-if-mismatch < "$co/debian-pkg/debian/patches/$p" || { echo "cannot apply $p"; return 1; }; done
    fi
}
run_fwupd() {
    local n="$1" rc=0
    fwupd_tree "$n-dom0" "$n" spec || return 1
    fwupd_tree "$n-vm" "$n" series || return 1
    VM_TREE="$WORK/$n-vm" DOM0_TREE="$WORK/$n-dom0" timeout 250 python3 "$DIR/harnesses/fwupd_harness.py" 2>&1 \
        | grep -E '^(FAIL: |ERROR: |Ran|OK|FAILED)' | sed 's/ in [0-9.]*s$//; s/^/    /'
    [ "${PIPESTATUS[0]}" -eq 0 ] || rc=1
    # the unit tests of the Qubes code in fwupd itself
    ( cd "$WORK/$n-dom0/contrib/qubes" && python3 -m unittest test.test_qubes_fwupdmgr 2>&1 | grep -E '^(Ran|OK|FAILED)' | sed 's/^/    unit tests: /' )
    return "$rc"
}

######## qubes-dummy-psu
run_dummy_psu() {
    local d="$WORK/$1" b="$WORK/$1-build" rc=0 json_inc
    json_inc="$(pkg-config --cflags json-c 2>/dev/null || echo -I/usr/include/json-c)"
    mkdir "$b"
    build_c "$b/module" -pthread -I "$DIR/harnesses/dummy_psu/kmock" -I "$d/module" "$DIR/harnesses/dummy_psu/harness.c" || return 1
    echo "  module/dummy_psu.c:"
    run_each "$b/module" || rc=1
    # shellcheck disable=SC2086
    build_c "$b/client" $json_inc -I "$d/receiver" "$DIR/harnesses/dummy_psu/client_harness.c" -ljson-c || return 1
    echo "  receiver/qubes-psu-client.c:"
    run_each "$b/client" || rc=1
    return "$rc"
}

######## qubes-dummy-backlight
run_dummy_backlight() { bash "$DIR/harnesses/set_brightness_harness.sh" "$WORK/$1/dom0/qubes.SetBrightness" 2>&1 | sed 's/^/    /;/^    ok:/d'; return "${PIPESTATUS[0]}"; }

######## qubes-linux-kernel
run_kernel() {
    local d="$WORK/$1" rc=0
    echo "  config-qubes:"
    bash "$DIR/harnesses/kernel_config_harness.sh" "$d" 2>&1 | sed 's/^/    /'; [ "${PIPESTATUS[0]}" -eq 0 ] || rc=1
    echo "  mod-sign.sh:"
    bash "$DIR/harnesses/mod_sign_harness.sh" "$d/mod-sign.sh" 2>&1 | sed 's/^/    /;/^    ok:/d'; [ "${PIPESTATUS[0]}" -eq 0 ] || rc=1
    echo "  kernel.spec.in:"
    bash "$DIR/harnesses/kernel_spec_harness.sh" "$d" 2>&1 | sed 's/^/    /;/^    ok:/d'; [ "${PIPESTATUS[0]}" -eq 0 ] || rc=1
    echo "  xen-pciback-pm-suspend.patch:"
    python3 "$DIR/harnesses/pciback_suspend_harness.py" "$d/xen-pciback-pm-suspend.patch" 2>&1 | sed 's/^/    /;/^    ok:/d'; [ "${PIPESTATUS[0]}" -eq 0 ] || rc=1
    return "$rc"
}

######## v4l2loopback
run_v4l2loopback() {
    local d="$WORK/$1" b="$WORK/$1-build"
    mkdir "$b"
    cp "$d/v4l2loopback.h" "$b/"
    "$DIR/harnesses/extract-function.sh" "$d/v4l2loopback.c" "static long v4l2loopback_control_ioctl(" > "$b/control_ioctl.c"
    build_c "$b/harness" -I "$b" "$DIR/harnesses/v4l2loopback_harness.c" || return 1
    run_each "$b/harness"
}

######## qubes-vmm-xen-guest
run_xen_guest() { bash "$DIR/harnesses/xen_version_harness.sh" "$WORK/$1/debian/transform_xen-version" 2>&1 | sed 's/^/    /;/^    ok:/d'; return "${PIPESTATUS[0]}"; }

######## qubes-trousers-changer
run_trousers() { bash "$DIR/harnesses/trousers_changer_harness.sh" "$WORK/$1" 2>&1 | sed 's/^/    /;/^    ok:/d'; return "${PIPESTATUS[0]}"; }

# the fwupd source tree
[ -n "${FWUPD_TARBALL:-}" ] || ! [ -f "$DIR/../dl/fwupd-$FWUPD_VERSION.tar.xz" ] || FWUPD_TARBALL="$DIR/../dl/fwupd-$FWUPD_VERSION.tar.xz"
if [ -n "${FWUPD_TARBALL:-}" ]; then cp "$FWUPD_TARBALL" "$WORK/fwupd.tar.xz"; else
    curl -sSL -o "$WORK/fwupd.tar.xz" "https://github.com/fwupd/fwupd/releases/download/$FWUPD_VERSION/fwupd-$FWUPD_VERSION.tar.xz" || exit 1
fi
section "fwupd-$FWUPD_VERSION.tar.xz"
if [ "$(sha256sum "$WORK/fwupd.tar.xz" | cut -d' ' -f1)" = "$FWUPD_SHA256" ]; then echo "checksum matches"; else
    echo "checksum of the fwupd tarball differs"
    MISMATCHES=$((MISMATCHES + 1))
fi

check qubes-fwupd run_fwupd
section "qubes-fwupd: packaging"
for f in "$WORK"/qubes-fwupd-after/0*.patch; do
    n="$(basename "$f")"
    grep -q "^Patch[0-9]*: $n\$" "$WORK/qubes-fwupd-after/fwupd.spec.in" || { echo "$n is not in fwupd.spec.in"; MISMATCHES=$((MISMATCHES + 1)); }
done
for p in $(cat "$WORK/qubes-fwupd-after/debian-pkg/debian/patches/series"); do
    [ -f "$WORK/qubes-fwupd-after/debian-pkg/debian/patches/$p" ] || { echo "series lists missing $p"; MISMATCHES=$((MISMATCHES + 1)); }
done
echo "every patch file has a Patch line, every line of the series has a file"
check qubes-dummy-psu run_dummy_psu
check qubes-dummy-backlight run_dummy_backlight
section "qubes-dummy-backlight: shell"
expect pass "qubes.SetBrightness syntax and shellcheck" shellcheck_not_worse qubes-dummy-backlight-before qubes-dummy-backlight-after dom0/qubes.SetBrightness
check qubes-linux-kernel run_kernel
section "qubes-linux-kernel: shell"
expect pass "mod-sign.sh syntax and shellcheck" shellcheck_not_worse qubes-linux-kernel-before qubes-linux-kernel-after mod-sign.sh
check v4l2loopback run_v4l2loopback
check qubes-vmm-xen-guest run_xen_guest
section "qubes-vmm-xen-guest: shell"
expect pass "transform_xen-version syntax" sh -n "$WORK/qubes-vmm-xen-guest-after/debian/transform_xen-version"
check qubes-trousers-changer run_trousers
section "qubes-trousers-changer: shell"
expect pass "sbin scripts syntax and shellcheck" shellcheck_not_worse qubes-trousers-changer-before qubes-trousers-changer-after sbin/tpm2_id sbin/trousers_changer_identify sbin/trousers_changer_migrate

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
[ "$MISMATCHES" -eq 0 ]
}

# The scratch directory and the checkouts do not appear in the output.
main 2>&1 | sed -u "s|$WORK|<scratch>|g; s|$REPOS_DIR|<repos>|g; s|$(dirname "$REPOS_DIR")|<repos-parent>|g; s|$DIR/||g"
status="${PIPESTATUS[0]}"
exit "$status"
