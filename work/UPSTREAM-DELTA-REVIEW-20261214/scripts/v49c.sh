#!/bin/bash
set -u
LANE=/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-REVIEW-20261214
cat > $LANE/work/vchan-build.sh <<'EOF'
set -u
dnf -y -q install gcc clang make xen-devel pkgconf-pkg-config >/dev/null 2>&1; echo "dnf_exit=$?"
cat /etc/fedora-release; gcc --version | head -1; clang --version | head -1; echo "xencontrol $(pkg-config --modversion xencontrol)"
build() { # name dir cc extra-cflags
  rm -rf /tmp/b; cp -a $2 /tmp/b; cd /tmp/b/vchan
  if CFLAGS="$4" make -f Makefile.linux CC="$3" >/tmp/build.log 2>&1; then
    echo "BUILD $1 cc=$3 extra=[$4]: OK ($(ls libvchan-xen.so* | tr '\n' ' ')) flags: $(grep -o -- '-DHAVE_[A-Z_]*' /tmp/build.log | sort -u | tr '\n' ' ')"
  else echo "BUILD $1 cc=$3 extra=[$4]: FAILED"; tail -12 /tmp/build.log; fi
  cd /
}
build upstream-866285a /base gcc ""
build upstream-866285a /base clang ""
build candidate /cand gcc ""
build candidate /cand clang ""
build candidate /cand gcc "-DHAVE_RELEASE_DOMAIN_DOMID_WATCH"
build candidate /cand gcc "-fsanitize=address,undefined"
echo "exported libvchan_ symbols: upstream=$(cd /tmp && rm -rf b2 && cp -a /base b2 && cd b2/vchan && make -f Makefile.linux >/dev/null 2>&1 && nm -D --defined-only libvchan-xen.so | grep -c ' T libvchan_') candidate=$(nm -D --defined-only /tmp/b/vchan/libvchan-xen.so | grep -c ' T libvchan_')"
cd /cand/vchan && for f in io.c init.c; do gcc -fsyntax-only -Wall -Wextra -Werror -D_GNU_SOURCE -DHAVE_XC_DOMAIN_GETINFO_SINGLE -DCONFIG_STUBDOM $f && echo "SYNTAX -DCONFIG_STUBDOM $f: OK" || echo "SYNTAX -DCONFIG_STUBDOM $f: FAILED"; done
EOF
podman run --rm -v $LANE/work/vchan-base:/base:ro -v $LANE/work/vchan-cand:/cand:ro -v $LANE/work/vchan-build.sh:/build.sh:ro registry.fedoraproject.org/fedora:44 bash /build.sh 2>&1 | tee $LANE/vchan-49/candidate-build.log
