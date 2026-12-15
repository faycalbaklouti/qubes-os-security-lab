#!/bin/bash
# Compile checks inside fedora:44: gcc and clang with the repository's -Wall -Wextra -Werror, the Xen 4.22
# watch define, ASan/UBSan, a -DCONFIG_STUBDOM syntax check and the exported symbol count, for each tree.
# usage (container): checks-f44.sh ; /src = work clone (ro)
set -u
dnf -y -q install gcc clang make pkgconf-pkg-config xen-devel git-core libasan libubsan binutils >/tmp/dnf.log 2>&1 \
  || { tail -20 /tmp/dnf.log; exit 1; }
git config --global --add safe.directory '*'
. /etc/os-release; echo "$PRETTY_NAME; $(gcc --version | head -1); $(clang --version | head -1); xencontrol $(pkg-config --modversion xencontrol)"
for ref in 866285a v49-rebased v49-revert; do
  rm -rf /t; mkdir /t; git -C /src archive "$ref" | tar x -C /t
  sha=$(git -C /src rev-parse --short=12 "$ref")
  for cc in gcc clang; do
    for extra in "" "-DHAVE_RELEASE_DOMAIN_DOMID_WATCH" "-fsanitize=address,undefined"; do
      make -s -C /t/vchan -f Makefile.linux clean >/dev/null 2>&1
      if CFLAGS="$extra" LDFLAGS="$([ "$extra" = "-fsanitize=address,undefined" ] && echo "$extra")" CC=$cc \
           make -s -C /t/vchan -f Makefile.linux libvchan-xen.so >/tmp/b.log 2>&1; then r=OK; else r=FAIL; fi
      echo "BUILD $ref ($sha) cc=$cc extra=[$extra]: $r"; [ $r = OK ] || tail -20 /tmp/b.log
    done
  done
  make -s -C /t/vchan -f Makefile.linux clean >/dev/null 2>&1
  CC=gcc make -s -C /t/vchan -f Makefile.linux libvchan-xen.so >/dev/null 2>&1
  echo "SYMBOLS $ref: $(nm -D --defined-only /t/vchan/libvchan-xen.so.1 | awk '{print $3}' | grep -c '^libvchan_') exported libvchan_* symbols; new vs 866285a: $(nm -D --defined-only /t/vchan/libvchan-xen.so.1 | awk '{print $3}' | grep '^libvchan_' | sort > /tmp/sym-$ref; comm -13 /tmp/sym-866285a /tmp/sym-$ref 2>/dev/null | tr '\n' ' ')"
  for f in io.c init.c; do
    if (cd /t/vchan && gcc -fsyntax-only -Wall -Wextra -Werror -DCONFIG_STUBDOM -DHAVE_XC_DOMAIN_GETINFO_SINGLE -D_GNU_SOURCE "$f") >/tmp/s.log 2>&1; then r=OK; else r=FAIL; fi
    echo "SYNTAX -DCONFIG_STUBDOM $ref $f: $r"; [ $r = OK ] || cat /tmp/s.log
  done
done
