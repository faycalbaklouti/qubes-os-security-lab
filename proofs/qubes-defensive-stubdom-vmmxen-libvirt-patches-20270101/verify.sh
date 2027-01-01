#!/bin/bash
# Checks the patch bundle against clean clones of the base commits and
# writes the result to verification.log next to this script.
#
#   REPOS_DIR         (required) directory with the clones qubes-core-libvirt-release4.3,
#                     qubes-vmm-xen-release4.3 and
#                     qubes-vmm-xen-stubdom-linux-release4.3
#   LIBVIRT_TARBALL   (optional) path of libvirt-10.5.0.tar.xz. When set, the
#                     libvirt patch queue is applied to it before and after the fix.
#   XEN_TARBALL       (optional) path of xen-4.19.6.tar.gz. When set, the Xen
#                     patch queue is applied to it with GNU patch and no fuzz.
#
# Exit status: 0 all checks passed, 1 a check failed, 2 a harness did not compile.
set -euo pipefail

OUT="$(cd "$(dirname "$0")" && pwd)"

# Run once more with stdout and stderr copied to verification.log.
if [ -z "${VERIFY_LOGGED:-}" ]; then
    : "${REPOS_DIR:?set REPOS_DIR to the directory with the release4.3 clones}"
    set +e
    VERIFY_LOGGED=1 bash "$0" "$@" 2>&1 | tee "$OUT/verification.log"
    exit "${PIPESTATUS[0]}"
fi

export HARNESS_DIR="$OUT/harnesses"
# shellcheck source=harnesses/common.sh
. "$HARNESS_DIR/common.sh"
# shellcheck source=harnesses/cases.sh
. "$HARNESS_DIR/cases.sh"

export GIT_AUTHOR_NAME=faycalbaklouti
export GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME"
export GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"

REPOS="$LIBVIRT_DIR $XEN_DIR $STUBDOM_DIR"
RUN="$(mktemp -d /tmp/verify-stubdom-xen-libvirt.XXXXXX)"
trap 'rm -rf "$RUN"' EXIT

fail() {
    echo "FAILED: $*"
    exit 1
}

# trees_json REPO FIELD: print base, head or tree; commits prints one SHA per line
trees_json() {
    python3 - "$OUT/trees.json" "$1" "$2" <<'PY'
import json, sys
path, repo, field = sys.argv[1:4]
entry = json.load(open(path))[repo]
if field == "commits":
    print("\n".join(c["sha"] for c in entry["commits"]))
else:
    print(entry[field])
PY
}

echo "##### tools"
# sed reads to the end of its input, so the tools never get SIGPIPE
cc --version | sed -n '1p'
git --version
busybox 2>&1 | sed -n '1p'
dash -c 'echo dash present' 2>&1 | sed -n '1p'
bash --version | sed -n '1p'
patch --version | sed -n '1p'

echo "##### base commits and patch series"
for r in $REPOS; do
    src="$REPOS_DIR/$r-release4.3"
    [ -e "$src/.git" ] || fail "$r-release4.3 is not a git checkout in REPOS_DIR"
    base="$(trees_json "$r" base)"
    git clone -q "$src" "$RUN/base/$r"
    git -C "$RUN/base/$r" checkout -q --detach "$base"
    [ "$(git -C "$RUN/base/$r" rev-parse HEAD)" = "$base" ] || fail "$r base is not $base"

    git clone -q "$RUN/base/$r" "$RUN/fixed/$r"
    git -C "$RUN/fixed/$r" -c commit.gpgsign=false am -q --whitespace=error \
        --committer-date-is-author-date "$OUT/patches/$r"/*.patch
    head="$(git -C "$RUN/fixed/$r" rev-parse HEAD)"
    tree="$(git -C "$RUN/fixed/$r" rev-parse 'HEAD^{tree}')"
    commits="$(git -C "$RUN/fixed/$r" rev-list --reverse "$base..HEAD")"
    [ "$head" = "$(trees_json "$r" head)" ] || fail "$r head SHA $head differs from trees.json"
    [ "$tree" = "$(trees_json "$r" tree)" ] || fail "$r tree SHA $tree differs from trees.json"
    [ "$commits" = "$(trees_json "$r" commits)" ] || fail "$r commit SHAs differ from trees.json"
    echo "$r: base $base"
    echo "$r: head $head tree $tree"
    echo "$r: $(echo "$commits" | wc -l) commits reproduced from the patches"
    git -C "$RUN/fixed/$r" diff --check "$base" HEAD || fail "$r has whitespace errors in its diff"
    echo "$r: git diff --check is clean"
done

echo "##### modified patch files are valid unified diffs"
checked=0
for r in $REPOS; do
    base="$(trees_json "$r" base)"
    for f in $(git -C "$RUN/fixed/$r" diff --name-only "$base" HEAD | grep '\.patch$'); do
        bash "$HARNESS_DIR/check_patch_hunks.sh" "$RUN/fixed/$r/$f" || fail "$r/$f has a bad hunk"
        echo "ok: $r/$f"
        checked=$((checked + 1))
    done
done
[ "$checked" -gt 0 ] || fail "no modified patch files found"

if [ -n "${LIBVIRT_TARBALL:-}" ]; then
    echo "##### libvirt patch queue on libvirt 10.5.0"
    mkdir "$RUN/libvirt-upstream"
    tar -xf "$LIBVIRT_TARBALL" -C "$RUN/libvirt-upstream" --strip-components=1
    git -C "$RUN/libvirt-upstream" init -q .
    git -C "$RUN/libvirt-upstream" add -A
    git -C "$RUN/libvirt-upstream" -c commit.gpgsign=false commit -q -m upstream
    for tree in base fixed; do
        git clone -q "$RUN/libvirt-upstream" "$RUN/libvirt-$tree"
        git -C "$RUN/libvirt-$tree" -c commit.gpgsign=false am -q --whitespace=nowarn \
            "$RUN/$tree/$LIBVIRT_DIR"/00*.patch
        echo "$tree: $(git -C "$RUN/libvirt-$tree" rev-list --count HEAD) commits after git am"
    done
    echo "##### libvirt patch queue with GNU patch and no fuzz"
    git clone -q "$RUN/libvirt-upstream" "$RUN/libvirt-gnu"
    for p in "$RUN/fixed/$LIBVIRT_DIR"/00*.patch; do
        patch -s -p1 --fuzz=0 -d "$RUN/libvirt-gnu" <"$p" || fail "GNU patch rejects $(basename "$p")"
    done
    echo "ok: $(ls "$RUN/fixed/$LIBVIRT_DIR"/00*.patch | wc -l) patches apply without fuzz"
    echo "##### libvirt domain_conf.c compiles with the fixed queue"
    meson setup "$RUN/libvirt-build" "$RUN/libvirt-fixed" -Dtests=disabled -Ddocs=disabled \
        -Ddriver_qemu=disabled -Ddriver_libxl=disabled -Ddriver_test=disabled \
        -Ddriver_remote=disabled -Ddriver_libvirtd=disabled -Dsystem=false \
        >"$RUN/meson.log" 2>&1 || { tail -n 30 "$RUN/meson.log"; fail "meson setup failed"; }
    ninja -C "$RUN/libvirt-build" src/conf/libvirt_conf.a.p/domain_conf.c.o \
        >"$RUN/ninja.log" 2>&1 || { tail -n 30 "$RUN/ninja.log"; fail "domain_conf.c does not compile"; }
    echo "ok: domain_conf.c.o built (libvirt 10.5.0 with the fixed queue)"
    # The optimizer drops the error report when the unknown type is tested
    # on the unsigned enum field instead of on an int.
    grep -aq "Unknown emulator type" "$RUN/libvirt-build/src/conf/libvirt_conf.a.p/domain_conf.c.o" ||
        fail "the unknown emulator type error is not in the compiled domain_conf.c"
    echo "ok: the unknown emulator type error is in the compiled code"
else
    echo "##### libvirt patch queue on libvirt 10.5.0: skipped (LIBVIRT_TARBALL not set)"
fi

if [ -n "${XEN_TARBALL:-}" ]; then
    echo "##### Xen patch queue on Xen 4.19.6 with GNU patch and no fuzz"
    mkdir "$RUN/xen"
    tar -xzf "$XEN_TARBALL" -C "$RUN/xen" --strip-components=1
    for p in "$RUN/fixed/$XEN_DIR"/[0-9]*.patch; do
        patch -s -p1 --fuzz=0 -d "$RUN/xen" <"$p" || fail "GNU patch rejects $(basename "$p")"
    done
    echo "ok: $(ls "$RUN/fixed/$XEN_DIR"/[0-9]*.patch | wc -l) patches apply without fuzz"
else
    echo "##### Xen patch queue on Xen 4.19.6: skipped (XEN_TARBALL not set)"
fi

echo "##### shell syntax of rootfs/init"
for tree in base fixed; do
    busybox sh -n "$RUN/$tree/$STUBDOM_DIR/rootfs/init" || fail "rootfs/init has a syntax error ($tree)"
    bash -n "$RUN/$tree/$STUBDOM_DIR/rootfs/init" || fail "rootfs/init has a syntax error in bash ($tree)"
    echo "ok: $tree"
done

echo "##### harness build (base and fixed)"
for tree in base fixed; do
    for c in $CASES; do
        if ! (build_case "$c" "$RUN/$tree" "$tree" "$RUN/build/$tree/$c"); then
            echo "harness $c did not build for the $tree tree"
            exit 2
        fi
    done
    echo "built: $CASES ($tree)"
done

echo "##### harness run: pass before and after (both), fail before and pass after (fix)"
total=0
for c in $CASES; do
    eval "list=\$SCENARIOS_$c"
    for item in $list; do
        name="${item%%:*}"
        kind="${item##*:}"
        set +e
        base_out="$(run_case "$c" "$name" "$RUN/build/base/$c" 2>&1)"
        base_rc=$?
        fixed_out="$(run_case "$c" "$name" "$RUN/build/fixed/$c" 2>&1)"
        fixed_rc=$?
        set -e
        [ "$fixed_rc" -eq 0 ] || fail "$c/$name fails on the fixed tree: $fixed_out"
        evidence="$(echo "$base_out" | grep -m1 -E 'FAIL|ERROR: AddressSanitizer|runtime error' |
            sed -e 's/^==[0-9]*==//' -e 's/ (pc .*//' -e 's/ at pc .*//' -e 's/^FAIL //' | cut -c1-110 || true)"
        case "$kind" in
            both)
                [ "$base_rc" -eq 0 ] || fail "$c/$name fails on the base tree: $base_out"
                printf 'ok   %-15s %-28s base PASS, fixed PASS\n' "$c" "$name"
                ;;
            fix)
                [ "$base_rc" -ne 0 ] || fail "$c/$name passes on the base tree, so it proves nothing"
                [ -n "$evidence" ] || fail "$c/$name fails on the base tree for no visible reason: $base_out"
                printf 'ok   %-15s %-28s base FAIL (%s), fixed PASS\n' "$c" "$name" "$evidence"
                ;;
        esac
        total=$((total + 1))
    done
done
echo "$total scenarios checked"

echo "ALL CHECKS PASSED"
