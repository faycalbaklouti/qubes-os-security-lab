#!/bin/bash
# Runs every check of this bundle before and after the fixes. The exit status is
# 0 only when each "before" run fails and each "after" run passes.
#
# "before" is the base commit of trees.json. For repositories whose tests live
# in the repository (qubes-core-vchan-socket, qubes-core-admin-client) it also
# has the test patches (NNb-*), which the fix patches (NNa-*) make pass. The
# other repositories have no test suite, so their checks are the programs in
# harnesses/, run against the tree. "after" is the base with every patch.
#
# The checkouts in REPOS_DIR are only read: each run uses a shared clone in a
# scratch directory that is removed at the end, and TMPDIR points into it.
#
# REPOS_DIR     checkouts of the repositories of trees.json
#               (default: the directory repos two levels above this script)
# LIBVIRT_REPO  libvirt clone with the tag of qubes-core-libvirt's version file
#               (default: REPOS_DIR/libvirt)
# VERIFY_TMP    directory for the scratch files, must allow running programs
#               (default: TMPDIR, else /tmp)
#
# Needs: git, gcc with AddressSanitizer and UBSan, make, python3 with cffi,
# nft, shellcheck, pylint, ocamlfind with lwt and ipaddr, and the Python
# packages that the qubes-core-admin-client tests use (lxml, rpm).
DIR="$(cd "$(dirname "$0")" && pwd)"
# run from the bundle, and harness output shows paths relative to it
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-$(cd "$DIR/../../repos" 2>/dev/null && pwd || echo /path/to/repos)}"
LIBVIRT_REPO="${LIBVIRT_REPO:-$REPOS_DIR/libvirt}"
WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/verifyXXXXXXXXXX")"
export TMPDIR="$WORK/tmp"
mkdir "$TMPDIR" || exit 1
export PYTHONDONTWRITEBYTECODE=1
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
MISMATCHES=0
cleanup() {
    rm -f /tmp/vchan.1.2.42.sock /tmp/vchan.1.2.43.sock
    rm -rf "$WORK"
}
trap cleanup EXIT

json() { python3 -c "import json,sys; d=json.load(open('$DIR/trees.json')); $1"; }
base_of() { json "print(d['$1']['base_commit'])"; }
tip_tree_of() { json "print(d['$1']['tip_tree'])"; }
# patches_of REPO KIND: patch files in order, KIND is all, test or fix
patches_of() { json "
for c in d['$1']['commits']:
    if '$2' in ('all', c['kind']): print('$DIR/' + c['patch'])"; }
section() { printf '\n######## %s\n' "$*"; }

# checkout REPO NAME KIND: shared clone at the base with the patches of KIND applied
checkout() {
    local repo="$1" name="$2" p
    git clone -q --shared --no-checkout "$REPOS_DIR/$repo" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" || exit 1
    for p in $(patches_of "$repo" "$3"); do
        git -C "$WORK/$name" "${GIT_ID[@]}" am -q "$p" || { echo "cannot apply $p"; exit 1; }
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
# in_tree TREE-DIR COMMAND...: the command in the checkout, output indented
in_tree() { local d="$WORK/$1"; shift; ( cd "$d" && "$@" ) 2>&1 | sed 's/^/    /'; return "${PIPESTATUS[0]}"; }

# lint_not_worse NAME BASE-DIR AFTER-DIR PYLINT-ARGS...: no message in the changed
# Python files that the base does not have (line numbers ignored)
lint_msgs() { ( cd "$1" && shift && PYTHONPATH="$PYTHONPATH_LINT" python3 -m pylint --score=n --reports=n \
    --msg-template='{path}: {msg_id} {obj} {msg}' "$@" 2>/dev/null | grep -v '^\*\*\*' | sort ); }
lint_not_worse() {
    local name="$1" before="$2" after="$3" files new
    shift 3
    files="$(git -C "$WORK/$after" diff --name-only "$(base_of "$name")" HEAD -- '*.py' | tr '\n' ' ')"
    # shellcheck disable=SC2086
    lint_msgs "$WORK/$before" "$@" $files > "$WORK/lint-before.txt"
    # shellcheck disable=SC2086
    lint_msgs "$WORK/$after" "$@" $files > "$WORK/lint-after.txt"
    new="$(comm -13 "$WORK/lint-before.txt" "$WORK/lint-after.txt")"
    if [ -z "$new" ]; then echo ">>> $name: pylint reports nothing new in the changed files"; else
        echo ">>> $name: new pylint messages:"; echo "$new"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}

######## runners: each runs one repository's checks in a checkout and returns the status
run_mirage() {
    local d="$WORK/$1" b="$WORK/mirage-build"
    rm -rf "$b"; mkdir "$b"
    cp "$DIR"/harnesses/mirage/*.ml "$b/"; cp "$d/my_dns.ml" "$b/my_dns.ml"
    ( cd "$b" && { ocamlfind ocamlopt -thread -package lwt,lwt.unix,ipaddr,threads.posix -linkpkg \
        my_nat.ml dns.ml udp_packet.ml dispatcher.ml mirage_crypto_rng.ml mirage_mtime.ml \
        mirage_sleep.ml rresult.ml my_dns.ml test_my_dns.ml -o test_my_dns > build.log 2>&1 \
        || { grep -v WARNING build.log; exit 1; }; }
        timeout 60 ./test_my_dns ) 2>&1 | sed 's/^/    /'
    return "${PIPESTATUS[0]}"
}
py_harness() { REPO_DIR="$WORK/$1" timeout 250 python3 "harnesses/$2" 2>&1 | grep -v '^\(/tmp\|/.*vchan-socket-proxy.c\| *[0-9]* |\| *|\)' | sed "s|$DIR/||g; s/^/    /"; return "${PIPESTATUS[0]}"; }
run_whonix() { py_harness "$1" whonix_firewall_harness.py; }
run_qvc() { py_harness "$1" qvc_harness.py; }
run_img() { py_harness "$1" img_converter_harness.py; }
run_yubikey() { py_harness "$1" yubikey_harness.py; }
run_thunderbird() { py_harness "$1" thunderbird_harness.py; }
run_stubdom() { py_harness "$1" stubdom_harness.py; }
run_libvirt() { LIBVIRT_REPO="$LIBVIRT_REPO" py_harness "$1" libvirt_patch_harness.py; }
run_vchan_xen() {
    local d="$WORK/$1" b="$WORK/vx-build"
    rm -rf "$b"; mkdir "$b"
    gcc -g -O2 -Wall -Wextra -Werror -fsanitize=address,undefined -I"$d/vchan" \
        "$DIR/harnesses/vchan_xen_harness.c" "$d/vchan/init.c" -o "$b/harness" 2>&1 | sed 's/^/    /'
    ASAN_OPTIONS=detect_leaks=1 "$b/harness" 2>&1 | sed 's/^/    /'
    return "${PIPESTATUS[0]}"
}
run_vchan_socket() {
    local d="$WORK/$1" b="$WORK/vs-build" rc=0 asan
    asan="$(gcc -print-file-name=libasan.so)"
    rm -rf "$b"; mkdir "$b"
    export CFLAGS="-fsanitize=address,undefined -fno-omit-frame-pointer -Wno-error=unused-result"
    export LDFLAGS="-fsanitize=address,undefined"
    make -C "$d" all > "$b/make.log" 2>&1 || { tail -5 "$b/make.log" | sed 's/^/    /'; return 1; }
    unset CFLAGS LDFLAGS
    # the library tests of the repository, with the sanitizers loaded into python
    ( cd "$d" && LD_PRELOAD="$asan" ASAN_OPTIONS=detect_leaks=0 timeout 280 python3 -m unittest discover -p 'test_*.py' 2>&1 \
        | grep -E '^(Ran|OK|FAILED|FAIL:|ERROR:)' ) | sed 's/^/    /'
    [ "${PIPESTATUS[0]}" -eq 0 ] || rc=1
    rm -f /tmp/vchan.1.2.42.sock /tmp/vchan.1.2.43.sock
    # libvchan_close() with a full event pipe needs the private structure
    gcc -g -O2 -Wall -Wextra -Werror -Wno-unused-result -pthread -fsanitize=address,undefined -I"$d/vchan" \
        "$DIR/harnesses/vchan_socket_close_harness.c" "$d"/vchan/{init,io,ring,socket}.c -o "$b/close" 2>&1 | sed 's/^/    /'
    VCHAN_SOCKET_DIR="$b" ASAN_OPTIONS=detect_leaks=0 timeout 30 "$b/close" 2>&1 | sed 's/^/    /'
    [ "${PIPESTATUS[0]}" -eq 0 ] || rc=1
    return "$rc"
}
# the new and changed tests of qubes-core-admin-client; test_010_import_appmenus of the
# postprocess tests fails on the base too (it needs a tool this host lacks)
run_admin_client() {
    local d="$WORK/$1" rc=0 t out
    export PYTHONPATH="$d/test-packages"
    for t in qubesadmin.tests.tools.qvm_start qubesadmin.tests.tools.qvm_notes qubesadmin.tests.backup.dispvm \
            qubesadmin.tests.backup.backupcompatibility.TC_00_QubesXML \
            qubesadmin.tests.tools.qvm_template.TC_00_qvm_template.test_301_repolist_enablerepo_disablerepo \
            qubesadmin.tests.tools.qvm_template_postprocess qubesadmin.tests.utils; do
        out="$( cd "$d" && timeout 280 python3 -m unittest -v "$t" 2>&1 )"
        # the summary of unittest lists every failed test as "FAIL: name" or "ERROR: name"
        if echo "$out" | grep -E '^(FAIL|ERROR): ' | grep -v test_010_import_appmenus > "$WORK/failed.txt"; then
            echo "    $t:"; sed 's/^/      /' "$WORK/failed.txt"; rc=1
        elif ! echo "$out" | grep -q '^Ran '; then
            echo "    $t: no tests ran"; echo "$out" | tail -3 | sed 's/^/      /'; rc=1
        else
            echo "    $t: $(echo "$out" | grep '^Ran ')"
        fi
    done
    unset PYTHONPATH
    return "$rc"
}

# check REPO TREE-NAME RUNNER BEFORE-KIND: before and after runs
check() {
    local repo="$1" runner="$2" before="$3"
    section "$repo"
    checkout "$repo" "$repo-before" "$before"
    checkout "$repo" "$repo-after" all
    tree_check "$repo" "$repo-after"
    expect fail "$repo before" "$runner" "$repo-before"
    expect pass "$repo after" "$runner" "$repo-after"
}

check qubes-mirage-firewall run_mirage none
check whonix-firewall run_whonix none
section "whonix-firewall: syntax of the changed scripts"
for f in usr/bin/whonix-workstation-firewall usr/libexec/whonix-firewall/firewall-common usr/libexec/whonix-firewall/firewall-restarter; do
    expect pass "bash -n $f" bash -n "$WORK/whonix-firewall-after/$f"
    expect pass "shellcheck $f" shellcheck -x -e SC1091 -S error "$WORK/whonix-firewall-after/$f"
done
check qubes-video-companion run_qvc none
PYTHONPATH_LINT="$WORK/qubes-video-companion-after/ci/test-packages" \
    lint_not_worse qubes-video-companion qubes-video-companion-before qubes-video-companion-after
check qubes-app-linux-img-converter run_img none
check qubes-app-yubikey run_yubikey none
section "qubes-app-yubikey: syntax"
expect pass "bash -n bin/yk-auth" bash -n "$WORK/qubes-app-yubikey-after/bin/yk-auth"
check qubes-app-thunderbird run_thunderbird none
check qubes-core-vchan-socket run_vchan_socket test
check qubes-core-vchan-xen run_vchan_xen none
check qubes-vmm-xen-stubdom-linux run_stubdom none
section "qubes-vmm-xen-stubdom-linux: syntax"
for f in rootfs/qubes.SetAudioVM rootfs/init; do
    expect pass "sh -n $f" sh -n "$WORK/qubes-vmm-xen-stubdom-linux-after/$f"
done
check qubes-core-libvirt run_libvirt none
check qubes-core-admin-client run_admin_client test
PYTHONPATH_LINT="$WORK/qubes-core-admin-client-after/test-packages" \
    lint_not_worse qubes-core-admin-client qubes-core-admin-client-before qubes-core-admin-client-after \
    --extension-pkg-whitelist=rpm,lxml

section "summary"
echo "left in /tmp: $(ls /tmp/vchan.*.sock 2>/dev/null | wc -l) vchan sockets"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
