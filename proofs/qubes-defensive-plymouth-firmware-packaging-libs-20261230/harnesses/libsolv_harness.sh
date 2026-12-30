#!/bin/bash
# Builds libsolv with the Debian patch series of REPO_DIR and asks the rpm
# state of the library which database it finds.
#
# The libsolv tarball of the version file is downloaded from GitHub (or taken
# from LIBSOLV_TARBALL) and checked against the .sha512 file of REPO_DIR. The
# patches of debian-pkg/debian/patches/series are applied with patch -p1. The
# library is built with librpm and tested with a small program, which is built
# with -Wall -Wextra -Werror and the address and undefined behaviour
# sanitizers, so that a leak of the state is an error. The headers of libsolv
# are given with -isystem, because repodata.h itself has an unused parameter.
# The headers of librpm and popt come from the system or, when they are
# missing, from the .deb files that apt-get download fetches into the scratch
# directory (nothing is installed).
#
# REPO_DIR         checkout of qubes-libsolv
# VERIFY_TMP       scratch directory
# LIBSOLV_TARBALL  optional path of libsolv-<version>.tar.gz
SB="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/libsolvXXXXXX")"
trap 'rm -rf "$SB"' EXIT
FAILED=0
result() {
    if [ "$1" = ok ]; then echo "    ok     $2"; else echo "    FAIL   $2"; [ -n "$3" ] && echo "         ${3//$SB/<sandbox>}"; FAILED=$((FAILED + 1)); fi
}
die() {
    echo "    FAIL   $1"
    exit 1
}

version="$(cat "$REPO_DIR/version")"
tarball="${LIBSOLV_TARBALL:-$SB/libsolv-$version.tar.gz}"
if [ ! -f "$tarball" ]; then
    curl -sSfL -o "$tarball" "https://github.com/openSUSE/libsolv/archive/refs/tags/$version.tar.gz" || die "cannot download libsolv $version"
fi
[ "$(sha512sum "$tarball" | cut -d' ' -f1)" = "$(cat "$REPO_DIR/libsolv-$version.tar.gz.sha512")" ] || die "wrong SHA512 of the libsolv tarball"

mkdir "$SB/src" "$SB/inc" "$SB/debs"
tar xzf "$tarball" -C "$SB/src" --strip-components=1
patches="$REPO_DIR/debian-pkg/debian/patches"
while read -r p; do
    patch -d "$SB/src" -p1 -s --no-backup-if-mismatch < "$patches/$p" || die "cannot apply $p"
done < "$patches/series"

if [ ! -f /usr/include/rpm/rpmio.h ] || [ ! -f /usr/include/popt.h ]; then
    (cd "$SB/debs" && apt-get download librpm-dev libpopt-dev > /dev/null 2>&1)
    for deb in "$SB"/debs/*.deb; do dpkg-deb -x "$deb" "$SB/inc"; done
fi
libdir="/usr/lib/$(gcc -print-multiarch)"
rpmlibs="$(ls "$libdir"/librpm.so "$libdir"/librpm.so.9 2> /dev/null | head -n 1);$(ls "$libdir"/librpmio.so "$libdir"/librpmio.so.9 2> /dev/null | head -n 1)"
mkdir "$SB/build"
(cd "$SB/build" &&
    cmake ../src -DENABLE_STATIC=1 -DDISABLE_SHARED=1 -DENABLE_RPMDB=ON -DENABLE_RPMDB_LIBRPM=ON \
        "-DRPMDB_LIBRARY=$rpmlibs" "-DCMAKE_C_FLAGS=-I$SB/inc/usr/include" > "$SB/cmake.log" 2>&1 &&
    make -j4 libsolv libsolvext > "$SB/make.log" 2>&1) || die "cannot build libsolv: $(tail -n 5 "$SB/make.log" "$SB/cmake.log" 2> /dev/null)"

cat > "$SB/stat.c" <<'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include "pool.h"
#include "repo_rpmdb.h"

extern int rpm_stat_database(void *rpmstate, void *stb);

int
main(int argc, char **argv)
{
  Pool *pool;
  void *state;
  struct stat sb;

  if (argc != 3)
    {
      fprintf(stderr, "usage: stat ROOT USE_HOMEDIR\n");
      return 2;
    }
  pool = pool_create();
  state = rpm_state_create_real(pool, argv[1], atoi(argv[2]));
  if (rpm_stat_database(state, &sb))
    printf("none\n");
  else
    printf("%ld\n", (long)sb.st_size);
  rpm_state_free(state);
  pool_free(pool);
  return 0;
}
EOF
gcc -Wall -Wextra -Werror -fsanitize=address,undefined -g \
    -isystem "$SB/src/src" -isystem "$SB/src/ext" -isystem "$SB/build/src" -isystem "$SB/inc/usr/include" \
    -o "$SB/stat" "$SB/stat.c" "$SB/build/ext/libsolvext.a" "$SB/build/src/libsolv.a" \
    $(echo "$rpmlibs" | tr ';' ' ') -lz -llzma -lzstd -lbz2 > "$SB/gcc.log" 2>&1 || die "cannot build the test program: $(cat "$SB/gcc.log")"

root="$SB/root"
mkdir -p "$root/var/lib/rpm" "$root/home/user/.rpmdb"
printf 'sys' > "$root/var/lib/rpm/Packages"
printf 'home123' > "$root/home/user/.rpmdb/Packages"

# stat ROOT USE_HOMEDIR EXPECTED LABEL: the size of the database file that the state finds
stat_case() {
    local got
    got="$(HOME=/home/user ASAN_OPTIONS=detect_leaks=1 "$SB/stat" "$1" "$2" 2>&1)"
    if [ "$got" = "$3" ]; then result ok "$4"; else result fail "$4" "wanted $3, got $got"; fi
}
stat_case "$root" 1 7 "the database in the home directory is used when it is asked for"
stat_case "$root" 0 3 "the system database is used when it is not asked for"
rm -r "$root/home/user/.rpmdb"
stat_case "$root" 1 3 "the system database is used when the home directory has none"

if [ "$FAILED" -eq 0 ]; then echo "    all checks passed"; else echo "    $FAILED checks failed"; fi
[ "$FAILED" -eq 0 ]
