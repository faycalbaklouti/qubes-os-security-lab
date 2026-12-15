#!/bin/bash
set -u
LANE=/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-REVIEW-20261214
WK=$LANE/work/qubes-core-vchan-xen
cd $WK
cp $LANE/vchan-49/resolved/io.c vchan/io.c
cp $LANE/vchan-49/resolved/libvchan_private.h vchan/libvchan_private.h
git add vchan/io.c vchan/libvchan_private.h
GIT_EDITOR=true git -c user.name='faycalbaklouti' -c user.email='133955468+faycalbaklouti@users.noreply.github.com' cherry-pick --continue 2>&1 | tail -2
git log --format='%h %an <%ae> %s' -3
git status --short | head -5
git diff --stat up/main HEAD
git format-patch -1 --stdout HEAD > $LANE/vchan-49/candidate-rebase-on-866285a.patch
git diff up/main HEAD > $LANE/vchan-49/candidate-rebase-on-866285a.diff
echo "candidate patch: $(wc -l < $LANE/vchan-49/candidate-rebase-on-866285a.patch) lines; old PR diff: $(git diff 6a629c8bd911 refs/remotes/pr/49 | wc -l) lines"
echo "=== Makefile.linux flags"; grep -n "CFLAGS\|CC\b" vchan/Makefile.linux | head -12
rm -rf $LANE/work/vchan-base $LANE/work/vchan-cand
mkdir -p $LANE/work/vchan-base $LANE/work/vchan-cand
git archive up/main | tar -x -C $LANE/work/vchan-base
git archive HEAD | tar -x -C $LANE/work/vchan-cand
cat > $LANE/work/vchan-build.sh <<'EOF'
set -u
dnf -y -q install gcc clang make xen-devel pkgconf-pkg-config >/dev/null 2>&1; echo "dnf_exit=$?"
cat /etc/fedora-release; gcc --version | head -1; clang --version | head -1; pkg-config --modversion xencontrol
build() { # name dir cc extra
  rm -rf /tmp/b; cp -a $2 /tmp/b; cd /tmp/b/vchan
  if make -f Makefile.linux CC="$3" EXTRA="$4" CFLAGS="-g -O2 -Wall -Wextra -Werror -fPIC $4" >/tmp/build.log 2>&1; then echo "BUILD $1 cc=$3 extra=[$4]: OK ($(ls libvchan-xen.so* | tr '\n' ' '))"; else echo "BUILD $1 cc=$3 extra=[$4]: FAILED"; tail -15 /tmp/build.log; fi
  cd /
}
build upstream-866285a /base gcc ""
build candidate /cand gcc ""
build candidate /cand clang ""
build candidate /cand gcc "-DHAVE_RELEASE_DOMAIN_DOMID_WATCH"
build candidate /cand gcc "-UHAVE_XC_DOMAIN_GETINFO_SINGLE"
cd /cand/vchan && for f in io.c init.c; do gcc -fsyntax-only -Wall -Wextra -Werror -DCONFIG_STUBDOM $(pkg-config --cflags xencontrol xenstore xenvchan 2>/dev/null) $f && echo "SYNTAX -DCONFIG_STUBDOM $f: OK" || echo "SYNTAX -DCONFIG_STUBDOM $f: FAILED"; done
nm -D --defined-only /tmp/b/vchan/libvchan-xen.so 2>/dev/null | grep -c " T libvchan_" | sed 's/^/exported libvchan_ symbols (last build): /'
EOF
podman run --rm -v $LANE/work/vchan-base:/base:ro -v $LANE/work/vchan-cand:/cand:ro -v $LANE/work/vchan-build.sh:/build.sh:ro registry.fedoraproject.org/fedora:44 bash /build.sh 2>&1 | tee $LANE/vchan-49/candidate-build.log
