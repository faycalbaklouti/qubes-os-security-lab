#!/bin/bash
# Checks every patch of this bundle against the base commits of trees.json.
#
# For each of the four repositories the script
#   1. applies the patches to a shared clone of the base commit and compares the
#      resulting tree with the tip_tree of trees.json,
#   2. checks the author of every patch and that no patch has a Co-authored-by
#      trailer,
#   3. runs the tests that the "tests:" patches add on the base commit
#      ("before", they must fail) and on the patched tree ("after", they must
#      pass).
# The exit status is 0 only when every check gives the expected result.
#
# The checkouts in QUBES_REPOS_DIR are only read.
#
# QUBES_REPOS_DIR  directory with checkouts of qubes-fwupd,
#                  qubes-app-linux-usb-proxy, qubes-app-linux-input-proxy and
#                  qubes-video-companion at the base commits of trees.json. The
#                  tests of the last three also import the modules of
#                  qubes-core-admin and qubes-core-qrexec, which need to be in
#                  the same directory.
# FWUPD_TARBALL    fwupd-2.0.16.tar.xz (default: downloaded from github.com)
#
# Needs: git, python3 with packaging, gcc with AddressSanitizer and UBSan,
# dash, bash, getopt, patch, tar, sha256sum, make, and curl without
# FWUPD_TARBALL.
OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-fwupd-usb-qvc.XXXXXX)" || exit 1
trap 'rm -rf "$RUN"' EXIT

FWUPD_VERSION=2.0.16
FWUPD_SHA256=79cce6b61d9ea531de0ef3b13e7f2682c699901b11f410b2ed91192618e1620e
AUTHOR='faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>'
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
export PYTHONDONTWRITEBYTECODE=1 PYTHONWARNINGS=ignore
MISMATCHES=0

for tool in git python3 gcc dash bash getopt patch tar sha256sum make; do
    command -v "$tool" >/dev/null || { echo "missing tool: $tool"; exit 2; }
done
for repo in qubes-fwupd qubes-app-linux-usb-proxy qubes-app-linux-input-proxy \
    qubes-video-companion qubes-core-admin qubes-core-qrexec; do
    [ -e "$REPOS_DIR/$repo/.git" ] || { echo "missing checkout: $repo"; exit 2; }
done

json() { python3 -c "import json; d=json.load(open('$OUT/trees.json')); $1"; }
section() { printf '\n######## %s\n' "$*"; }
mismatch() { echo "MISMATCH: $*"; MISMATCHES=$((MISMATCHES + 1)); }

# clone REPO NAME before|after: shared clone at the base, with the patches for "after"
clone() {
    local repo="$1" name="$2" base p
    base="$(json "print(d['$repo']['base_commit'])")"
    git clone -q --shared --no-checkout "$REPOS_DIR/$repo" "$RUN/$name" || exit 1
    git -C "$RUN/$name" checkout -q --detach "$base" || exit 1
    [ "$3" = after ] || return 0
    for p in $(json "
for c in d['$repo']['commits']: print(c['patch'])"); do
        git -C "$RUN/$name" "${GIT_ID[@]}" am -q --whitespace=nowarn "$OUT/$p" ||
            { echo "cannot apply $p"; exit 1; }
    done
}

# tree_and_authors REPO NAME: the patched tree is the tip tree, who wrote the patches
tree_and_authors() {
    local repo="$1" name="$2" want got p
    want="$(json "print(d['$repo']['tip_tree'])")"
    got="$(git -C "$RUN/$name" rev-parse 'HEAD^{tree}')"
    if [ "$want" = "$got" ]; then echo "tree $got matches trees.json"; else mismatch "$repo tree $got, expected $want"; fi
    for p in $(json "
for c in d['$repo']['commits']: print(c['patch'])"); do
        if [ "$(sed -n 's/^From: //p;/^$/q' "$OUT/$p" | head -n 1)" != "$AUTHOR" ]; then mismatch "author of $p"; fi
        if grep -qi '^Co-authored-by:' "$OUT/$p"; then mismatch "Co-authored-by in $p"; fi
    done
    echo "patches: $(json "print(len(d['$repo']['commits']))"), author $AUTHOR, no Co-authored-by"
}

# overlay_tests REPO BEFORE AFTER: put the files of the tests patches into the base tree
overlay_tests() {
    local repo="$1" before="$2" after="$3" f
    for f in $(git -C "$RUN/$after" diff --name-only --diff-filter=A \
        "$(json "print(d['$repo']['base_commit'])")" HEAD -- '*test_*.py'); do
        mkdir -p "$(dirname "$RUN/$before/$f")"
        git -C "$RUN/$after" show "HEAD:$f" > "$RUN/$before/$f"
    done
}

# expect NAME fail|pass STATUS LOG: compare the exit status with the expectation
expect() {
    local name="$1" want="$2" status="$3" log="$4"
    grep -E '^(Ran |OK|FAILED)' "$log" | sed 's/ in [0-9.]*s$//; s/^/    /'
    if [ "$want" = fail ] && [ "$status" -ne 0 ]; then
        echo "  $name: fails as expected ($(grep -cE '^(FAIL|ERROR):' "$log") failing tests)"
    elif [ "$want" = pass ] && [ "$status" -eq 0 ]; then
        echo "  $name: passes as expected"
    else
        mismatch "$name: exit status $status, expected $want"
        tail -n 30 "$log"
    fi
}

# run_tests NAME fail|pass DIR CMD...: run the command in the tree, log to a file
run_tests() {
    local name="$1" want="$2" dir="$3" log status
    shift 3
    log="$RUN/log-$RANDOM"
    ( cd "$RUN/$dir" && "$@" ) > "$log" 2>&1
    status=$?
    expect "$name" "$want" "$status" "$log"
}

QUBES_PATH="$REPOS_DIR/qubes-core-admin:$REPOS_DIR/qubes-core-qrexec"

############################################################ qubes-fwupd
section "fwupd-$FWUPD_VERSION.tar.xz"
if [ -n "${FWUPD_TARBALL:-}" ]; then cp "$FWUPD_TARBALL" "$RUN/fwupd.tar.xz"; else
    curl -sSL -o "$RUN/fwupd.tar.xz" \
        "https://github.com/fwupd/fwupd/releases/download/$FWUPD_VERSION/fwupd-$FWUPD_VERSION.tar.xz" || exit 1
fi
if [ "$(sha256sum "$RUN/fwupd.tar.xz" | cut -d' ' -f1)" = "$FWUPD_SHA256" ]; then echo "checksum matches"; else
    echo "checksum of the fwupd tarball differs"; exit 1
fi

# fwupd_tree NAME CHECKOUT: the release with the patches of fwupd.spec.in
fwupd_tree() {
    local name="$1" co="$2" p
    mkdir "$RUN/$name"
    tar xf "$RUN/fwupd.tar.xz" -C "$RUN/$name" --strip-components=1 || return 1
    for p in $(sed -n 's/^Patch[0-9]*: *//p' "$RUN/$co/fwupd.spec.in"); do
        patch -s -p1 -d "$RUN/$name" -i "$RUN/$co/$p" || { echo "cannot apply $p"; return 1; }
    done
}

section "qubes-fwupd: patches"
clone qubes-fwupd fw-before before
clone qubes-fwupd fw-after after
tree_and_authors qubes-fwupd fw-after
for f in "$RUN"/fw-after/0*.patch; do
    n="${f##*/}"
    grep -q "^Patch[0-9]*: $n\$" "$RUN/fw-after/fwupd.spec.in" || mismatch "$n is not in fwupd.spec.in"
done
section "qubes-fwupd: unit tests of contrib/qubes"
fwupd_tree fwupd-before fw-before || exit 1
fwupd_tree fwupd-after fw-after || exit 1
cp "$RUN/fwupd-after/contrib/qubes/test/test_qubes_fwupdmgr.py" "$RUN/fwupd-before/contrib/qubes/test/"
run_tests "before (base patches, new tests)" fail fwupd-before/contrib/qubes \
    python3 -m unittest test.test_qubes_fwupdmgr
run_tests "after (all patches)" pass fwupd-after/contrib/qubes \
    python3 -m unittest test.test_qubes_fwupdmgr

############################################################ usb-proxy
section "qubes-app-linux-usb-proxy"
clone qubes-app-linux-usb-proxy usb-before before
clone qubes-app-linux-usb-proxy usb-after after
tree_and_authors qubes-app-linux-usb-proxy usb-after
overlay_tests qubes-app-linux-usb-proxy usb-before usb-after
export PYTHONPATH="$QUBES_PATH"
run_tests "before (base, new tests)" fail usb-before \
    python3 -m unittest qubesusbproxy.test_shell_scripts qubesusbproxy.test_dom0_helpers
run_tests "after (all patches)" pass usb-after \
    python3 -m unittest -v qubesusbproxy.test_shell_scripts qubesusbproxy.test_dom0_helpers
( cd "$RUN/usb-after" && bash -n src/usb-export && dash -n src/usb-import ) &&
    echo "  syntax of usb-export (bash) and usb-import (dash): ok" || mismatch "script syntax"
unset PYTHONPATH

############################################################ input-proxy
section "qubes-app-linux-input-proxy"
clone qubes-app-linux-input-proxy inp-before before
clone qubes-app-linux-input-proxy inp-after after
tree_and_authors qubes-app-linux-input-proxy inp-after
overlay_tests qubes-app-linux-input-proxy inp-before inp-after
run_tests "before (base, new tests)" fail inp-before \
    python3 -m unittest qubesinputproxy.test_input_trigger qubesinputproxy.test_register_device
run_tests "after (all patches)" pass inp-after \
    python3 -m unittest -v qubesinputproxy.test_input_trigger qubesinputproxy.test_register_device
run_tests "make -C src (-Wall -Wextra -Werror)" pass inp-after make -C src

############################################################ video-companion
section "qubes-video-companion"
clone qubes-video-companion qvc-before before
clone qubes-video-companion qvc-after after
tree_and_authors qubes-video-companion qvc-after
overlay_tests qubes-video-companion qvc-before qvc-after
export PYTHONPATH="$QUBES_PATH"
run_tests "before (base, new tests)" fail qvc-before python3 -m unittest discover -s tests
run_tests "after (all patches)" pass qvc-after python3 -m unittest discover -v -s tests
unset PYTHONPATH
if command -v shellcheck >/dev/null; then
    run_tests "shellcheck of the receiver" pass qvc-after \
        shellcheck -x -e SC1117 receiver/qubes-video-companion
fi

section "result"
if [ "$MISMATCHES" -eq 0 ]; then echo "all checks gave the expected result"; else echo "$MISMATCHES mismatches"; fi
exit "$((MISMATCHES != 0))"
