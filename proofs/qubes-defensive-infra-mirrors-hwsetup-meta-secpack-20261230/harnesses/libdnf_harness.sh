#!/bin/bash
# Checks the quilt patches of qubes-libdnf 0006 and 0007 against upstream.
#
# REPO_DIR         checkout of qubes-libdnf (the patches are in debian-pkg/debian/patches)
# LIBDNF_UPSTREAM  checkout of libdnf with the tag 0.55.2 (default: cloned from GitHub)
#
# The whole series is applied to upstream with patch(1). The two changed
# regions of libdnf/dnf-context.cpp are then cut out of the patched file and
# compiled into small programs that run them with GLib (AddressSanitizer,
# warnings and criticals fatal). Exit status 0 only when every check passes.
HERE="$(cd "$(dirname "$0")" && pwd)"
PATCHES="$REPO_DIR/debian-pkg/debian/patches"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/libdnf-harnessXXXXXXXX")"
trap 'rm -rf "$WORK"' EXIT
FAILED=0
check() { # check NAME COMMAND...
    local name="$1"; shift
    if "$@" > "$WORK/out" 2>&1; then echo "ok   $name"; else
        echo "FAIL $name"; sed 's/^/     /' "$WORK/out" | head -12; FAILED=$((FAILED + 1))
    fi
}

if [ -z "$LIBDNF_UPSTREAM" ]; then
    git clone -q --depth 1 --branch 0.55.2 https://github.com/rpm-software-management/libdnf.git "$WORK/upstream" || exit 1
    LIBDNF_UPSTREAM="$WORK/upstream"
fi
git clone -q --shared --no-checkout "$LIBDNF_UPSTREAM" "$WORK/tree" || exit 1
git -C "$WORK/tree" checkout -q 0.55.2 || exit 1

apply_series() {
    local p
    while read -r p; do
        [ -n "$p" ] || continue
        echo "$p"
        patch -p1 --no-backup-if-mismatch < "$PATCHES/$p" || return 1
    done < "$PATCHES/series"
}
cd "$WORK/tree" || exit 1
check "the 13 patches apply to libdnf 0.55.2" apply_series
SRC="$WORK/tree/libdnf/dnf-context.cpp"

region() { # region FIRST-PATTERN LAST-PATTERN OUTPUT
    sed -n "/$1/,/$2/p" "$SRC" > "$3"
}
region 'setup a file monitor on the rpmdb' 'if (priv->monitor_rpmdb == NULL)' "$WORK/rpmdb.inc"
printf '        return FALSE;\n    }\n' >> "$WORK/rpmdb.inc"
region '\/\* get keys \*\/' 'dnf_context_set_release_ver' "$WORK/os-release.inc"
echo '    return TRUE;' >> "$WORK/os-release.inc"

PKG="$(pkg-config --cflags --libs glib-2.0 gio-2.0)"
CFLAGS=(-g -O1 -Wall -Werror -fsanitize=address,undefined -fno-omit-frame-pointer)
build() { # build SOURCE FRAGMENT OUTPUT
    # shellcheck disable=SC2086
    gcc "${CFLAGS[@]}" -DFRAGMENT="\"$2\"" "$1" -o "$3" $PKG
}
check "the region of patch 0006 compiles" build "$HERE/libdnf/rpmdb_fallback.c" "$WORK/rpmdb.inc" "$WORK/rpmdb"
check "the region of patch 0007 compiles" build "$HERE/libdnf/os_release.c" "$WORK/os-release.inc" "$WORK/os-release"

export HOME="$WORK/home"
mkdir -p "$HOME"
export ASAN_OPTIONS=detect_leaks=1
check "0006: the fallback to /var/lib/rpm works, leaves no error and leaks nothing" "$WORK/rpmdb" 1
check "0006: two failures give one error, no warning and no leak" "$WORK/rpmdb" 2
check "0007: debian, fedora and an id with a broken quote" "$WORK/os-release"

if [ "$FAILED" -eq 0 ]; then echo "all checks passed"; else echo "$FAILED check(s) failed"; fi
[ "$FAILED" -eq 0 ]
