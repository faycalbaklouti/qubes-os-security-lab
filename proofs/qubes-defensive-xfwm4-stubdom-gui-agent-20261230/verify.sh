#!/usr/bin/env bash
# Checks the patches in this directory.
#
# For each fix the test runs against the original code (it must fail) and
# against the patched code (it must pass). The original code is the base
# commit named below. The patched code is that commit with the numbered
# patch files applied, so the patch files themselves are what is tested.
# Sources come from GitHub unless REPOS points to a directory with local
# clones named like the repositories.
#
# Needs: git, gcc with the glib-2.0, x11, xdamage, xcomposite, xcursor,
# xfixes, dbus-1, libpng and pam development files, libasan and libubsan,
# xvfb-run, xrandr, shellcheck, patch, bzip2, curl, network access.
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
ORIG_TMP="${TMPDIR:-/tmp}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export TMPDIR="$WORK/tmp"
mkdir -p "$TMPDIR"
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_SYSTEM=/dev/null
failed=0
checks=0

BASE_XFWM4=4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f
BASE_STUBDOM=9c7c0302c40b8c1c31accabe66fc40bff443996f
BASE_GUI_AGENT=da90c4ff73e9db5f6a25971af29737cce039d149
BASE_GUI_COMMON=f8237f662f1b8dd66388bad6616b5764be705a14
BASE_VCHAN_XEN=866285adb87896e3e25d97c5865e3fef1ec73689
XFWM4_TARBALL_URL=https://archive.xfce.org/src/xfce/xfwm4/4.18/xfwm4-4.18.0.tar.bz2

SAN="-fsanitize=address,undefined -fno-sanitize-recover=undefined"
CFLAGS_ALL="-Wall -Wextra -Werror -g"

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
    fi
}

apply() { # dir patch...
    local dir=$1 p
    shift
    for p in "$@"; do
        patch -p1 --fuzz=0 -s -d "$dir" < "$p" || return 1
    done
}

ok() { echo "ok   $*"; checks=$((checks + 1)); }
bad() { echo "FAIL $*"; checks=$((checks + 1)); failed=$((failed + 1)); }

try() { # description command...
    local desc=$1
    shift
    if "$@"; then ok "$desc"; else bad "$desc"; fi
}

build() { # name command...
    local name=$1
    shift
    if "$@" > "$WORK/build.log" 2>&1; then
        ok "build: $name"
    else
        bad "build: $name"
        sed 's/^/     /' "$WORK/build.log" | head -20
        return 1
    fi
}

# run_test name expected(fail|pass) command...
# A "fail" test must exit non-zero and its decisive lines are shown.
run_test() {
    local name=$1 want=$2 rc
    shift 2
    "$@" > "$WORK/test.log" 2>&1
    rc=$?
    grep -E '^(ok|FAIL) |wrong result|SUMMARY: AddressSanitizer|SUMMARY: Undefined|runtime error' "$WORK/test.log" | sed "s#$WORK#\$WORK#g; s#$ORIG_TMP#/tmp#g" | cut -c1-160 | head -14 | sed 's/^/     /'
    if [ "$want" = fail ] && [ "$rc" -ne 0 ]; then
        ok "$name fails on the original code (exit $rc)"
    elif [ "$want" = pass ] && [ "$rc" -eq 0 ]; then
        ok "$name passes on the patched code"
    else
        bad "$name: exit $rc, expected $want"
    fi
}

shellcheck_count() { shellcheck -x -e SC1117 -f gcc "$1" 2>/dev/null | wc -l; }

echo "== sources"
fetch qubes-desktop-linux-xfce4-xfwm4 $BASE_XFWM4 "$WORK/xfwm4-repo"
fetch qubes-gui-agent-xen-hvm-stubdom $BASE_STUBDOM "$WORK/stubdom-before"
fetch qubes-gui-agent-linux $BASE_GUI_AGENT "$WORK/agent-before"
fetch qubes-gui-common $BASE_GUI_COMMON "$WORK/gui-common"
fetch qubes-core-vchan-xen $BASE_VCHAN_XEN "$WORK/vchan-xen"
cp -a "$WORK/stubdom-before" "$WORK/stubdom-after"
cp -a "$WORK/agent-before" "$WORK/agent-after"
try "02a, 02b apply to the base commit with no fuzz" \
    apply "$WORK/stubdom-after" "$DIR"/02a-*.patch "$DIR"/02b-*.patch
try "03a to 03g apply to the base commit with no fuzz" \
    apply "$WORK/agent-after" "$DIR"/03a-*.patch "$DIR"/03b-*.patch "$DIR"/03c-*.patch \
    "$DIR"/03d-*.patch "$DIR"/03e-*.patch "$DIR"/03f-*.patch "$DIR"/03g-*.patch

echo "== 01 xfwm4: getQubesVmName()"
curl -fsSL -o "$WORK/xfwm4.tar.bz2" "$XFWM4_TARBALL_URL"
expected=$(cut -d' ' -f1 "$WORK/xfwm4-repo/xfwm4-4.18.0.tar.bz2.sha512")
actual=$(sha512sum "$WORK/xfwm4.tar.bz2" | cut -d' ' -f1)
try "xfwm4 4.18.0 tarball matches the repository checksum" [ "$expected" = "$actual" ]
mkdir "$WORK/xfwm4-before"
tar -xjf "$WORK/xfwm4.tar.bz2" -C "$WORK/xfwm4-before" --strip-components=1
series=$(grep -E '^Patch[0-9]+:' "$WORK/xfwm4-repo/xfwm4.spec.in" | sed 's/^Patch[0-9]*: *//')
qubes_patches=()
for p in $series; do qubes_patches+=("$WORK/xfwm4-repo/$p"); done
try "the ${#qubes_patches[@]} Qubes patches apply to xfwm4 4.18.0" \
    apply "$WORK/xfwm4-before" "${qubes_patches[@]}"
cp -a "$WORK/xfwm4-repo" "$WORK/xfwm4-repo-after"
try "01 applies to the packaging repository with no fuzz" \
    apply "$WORK/xfwm4-repo-after" "$DIR"/01-*.patch
new_patch=$(ls "$WORK"/xfwm4-repo-after/0010-*.patch)
series_after=$(grep -E '^Patch[0-9]+:' "$WORK/xfwm4-repo-after/xfwm4.spec.in" | sed 's/^Patch[0-9]*: *//')
cp -a "$WORK/xfwm4-repo-after/series-debian.conf" "$WORK/series-after"
try "the spec file lists the new patch last" [ "$(echo "$series_after" | tail -n 1)" = "$(basename "$new_patch")" ]
try "series-debian.conf lists the new patch" grep -qx "$(basename "$new_patch")" "$WORK/series-after"
cp -a "$WORK/xfwm4-before" "$WORK/xfwm4-after"
try "the new patch applies on top of the Qubes patches with no fuzz" \
    apply "$WORK/xfwm4-after" "$new_patch"

snippet() { # client.c -> the code between getQubesLabel() and clientCreateTitleName()
    awk '/^getQubesLabel \(/ {s=1} s==1 && /^}$/ {s=2; next} s==2 && /^static gchar\*$/ {exit} s==2 {print}' "$1"
}
for v in before after; do
    snippet "$WORK/xfwm4-$v/src/client.c" > "$WORK/xfwm4-$v.snippet.c"
    # shellcheck disable=SC2046,SC2086
    build "xfwm4 harness on the $v code" gcc $CFLAGS_ALL $SAN -DSNIPPET="\"$WORK/xfwm4-$v.snippet.c\"" \
        "$DIR/xfwm4-vmname-harness.c" $(pkg-config --cflags --libs glib-2.0 x11) -o "$WORK/xfwm4-$v.bin"
done
run_test "xfwm4 VM name test" fail xvfb-run -a "$WORK/xfwm4-before.bin"
run_test "xfwm4 VM name test" pass xvfb-run -a "$WORK/xfwm4-after.bin"

echo "== 01 xfwm4: open pull requests 26 and 27"
git init -q "$WORK/prs"
for pr in 26 27; do
    git -C "$WORK/prs" fetch -q --depth 1 https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4.git "pull/$pr/head"
    name=$(git -C "$WORK/prs" ls-tree --name-only FETCH_HEAD | grep '^0010-')
    git -C "$WORK/prs" show "FETCH_HEAD:$name" > "$WORK/pr$pr.patch"
    cp -a "$WORK/xfwm4-before" "$WORK/xfwm4-pr$pr"
    try "the new patch applies after the patch of pull request $pr ($name)" \
        apply "$WORK/xfwm4-pr$pr" "$WORK/pr$pr.patch" "$new_patch"
done

echo "== 02 stubdom: read_data(), write_data()"
for v in before after; do
    # shellcheck disable=SC2086
    build "stubdom harness on the $v code" gcc $CFLAGS_ALL $SAN -I"$DIR/stubdom-stubs" \
        -I"$WORK/stubdom-$v/include" "$WORK/stubdom-$v/gui-common/txrx-vchan.c" \
        "$WORK/stubdom-$v/gui-common/double-buffer.c" "$DIR/stubdom-vchan-harness.c" \
        -o "$WORK/stubdom-$v.bin"
done
export ASAN_OPTIONS=exitcode=77
run_test "stubdom vchan test" fail "$WORK/stubdom-before.bin"
run_test "stubdom vchan test" pass "$WORK/stubdom-after.bin"

echo "== 03 gui-agent-linux"
mkdir "$WORK/inc"
ln -s "$WORK/agent-after/pulse/pulsecore-16.1" "$WORK/inc/pulsecore"
cp "$DIR/stubs/ltdl.h" "$DIR/stubs/qubesdb-client.h" "$WORK/inc/"
LIBX="$(pkg-config --libs x11 xdamage xcomposite xcursor xfixes)"
for v in before after; do
    t="$WORK/agent-$v"
    # shellcheck disable=SC2046,SC2086
    build "vmside harness on the $v code" gcc $CFLAGS_ALL $SAN -fno-pie -no-pie \
        -I"$t/include" -I"$t/gui-agent" -I"$WORK/gui-common/include" \
        -I"$WORK/vchan-xen/vchan" -I"$WORK/inc" $(pkg-config --cflags dbus-1 libpng) \
        "$DIR/vmside-xembed-harness.c" "$t/gui-agent/list.c" "$t/gui-agent/error.c" \
        -o "$WORK/vmside-$v.bin" -Wl,--unresolved-symbols=ignore-all $LIBX
    # shellcheck disable=SC2046,SC2086
    build "pulse harness on the $v code" gcc $CFLAGS_ALL $SAN -fno-pie -no-pie \
        -I"$t/pulse" -I"$WORK/inc" -I"$WORK/vchan-xen/vchan" -DHAVE_CONFIG_H \
        -DHAVE_QUBESDB_CLIENT_H -DLIBPULSE_VERSION='"16.1"' $(pkg-config --cflags glib-2.0) \
        "$DIR/pulse-sink-render-harness.c" -o "$WORK/pulse-$v.bin" \
        -Wl,--unresolved-symbols=ignore-all
    # shellcheck disable=SC2046,SC2086
    build "runuser harness on the $v code" gcc $CFLAGS_ALL $SAN -fno-pie -no-pie \
        -I"$DIR/stubs" -I"$t/gui-agent" $(pkg-config --cflags dbus-1) \
        "$DIR/runuser-harness.c" -o "$WORK/runuser-$v.bin" \
        -Wl,--unresolved-symbols=ignore-all
done
run_test "vmside _XEMBED_INFO test" fail xvfb-run -a "$WORK/vmside-before.bin"
run_test "vmside _XEMBED_INFO test" pass xvfb-run -a "$WORK/vmside-after.bin"
run_test "pulse render test" fail "$WORK/pulse-before.bin"
run_test "pulse render test" pass "$WORK/pulse-after.bin"
run_test "runuser test" fail "$WORK/runuser-before.bin"
run_test "runuser test" pass "$WORK/runuser-after.bin"
run_test "monitor layout test" fail bash "$DIR/monitor-layout-test.sh" \
    "$WORK/agent-before/appvm-scripts/usrbin/qubes-set-monitor-layout"
run_test "monitor layout test" pass bash "$DIR/monitor-layout-test.sh" \
    "$WORK/agent-after/appvm-scripts/usrbin/qubes-set-monitor-layout"

before=$(shellcheck_count "$WORK/agent-before/appvm-scripts/usrbin/qubes-set-monitor-layout")
after=$(shellcheck_count "$WORK/agent-after/appvm-scripts/usrbin/qubes-set-monitor-layout")
if [ "$after" -le "$before" ]; then
    ok "shellcheck findings of qubes-set-monitor-layout: $before before, $after after"
else
    bad "shellcheck findings of qubes-set-monitor-layout grew from $before to $after"
fi

echo
if [ "$failed" -eq 0 ]; then
    echo "verify: all $checks checks passed"
else
    echo "verify: $failed of $checks checks failed"
fi
exit "$failed"
