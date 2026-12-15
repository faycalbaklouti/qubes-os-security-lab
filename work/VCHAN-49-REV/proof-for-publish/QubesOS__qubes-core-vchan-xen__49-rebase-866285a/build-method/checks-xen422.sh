#!/bin/bash
# Build Xen 4.22.0's tool libraries from source and build libvchan against them; pkg-config then reports
# xencontrol 4.22.0, so Makefile.linux defines HAVE_RELEASE_DOMAIN_DOMID_WATCH by itself.
# usage (container): checks-xen422.sh ; /src = work clone (ro), /xen.git = Xen bare repository (ro)
set -u
dnf -y -q install gcc make git-core python3 python3-devel libuuid-devel yajl-devel zlib-devel ncurses-devel \
  bison flex xz-devel bzip2-devel libzstd-devel lzo-devel perl diffutils which acpica-tools pkgconf-pkg-config \
  findutils >/tmp/dnf.log 2>&1 || { tail -20 /tmp/dnf.log; exit 1; }
git config --global --add safe.directory '*'
git clone -q --depth 1 --branch RELEASE-4.22.0 file:///xen.git /x || exit 1
echo "xen source: $(git -C /x describe --tags) $(git -C /x rev-parse --short=12 HEAD)"
cd /x
./configure -q --prefix=/usr --libdir=/usr/lib64 --disable-stubdom --disable-docs --disable-qemu-traditional \
  --disable-rombios --disable-seabios --disable-ipxe --disable-ovmf --disable-golang --disable-pygrub \
  --disable-ocamltools --disable-xsmpolicy --disable-monitors --with-system-qemu=/usr/bin/qemu-system-i386 \
  >/tmp/conf.log 2>&1 || { tail -30 /tmp/conf.log; exit 1; }
make -s -C tools/include -j8 >/tmp/inc.log 2>&1 || { tail -30 /tmp/inc.log; exit 1; }
make -s -C tools/libs -j8 >/tmp/libs.log 2>&1 || { tail -30 /tmp/libs.log; exit 1; }
make -s -C tools/include install DESTDIR=/xen422 >/tmp/inst.log 2>&1 || { tail -30 /tmp/inst.log; exit 1; }
make -s -C tools/libs install DESTDIR=/xen422 >>/tmp/inst.log 2>&1 || { tail -30 /tmp/inst.log; exit 1; }
export PKG_CONFIG_PATH=$(dirname "$(find /xen422 /x/tools/pkg-config -name xencontrol.pc | head -1)")
echo "pkg-config dir: $PKG_CONFIG_PATH"
echo "pkg-config xencontrol: $(pkg-config --modversion xencontrol)"
for ref in 866285a v49-rebased; do
  rm -rf /t; mkdir /t; git -C /src archive "$ref" | tar x -C /t
  if CFLAGS="-I/xen422/usr/include" LDFLAGS="-L/xen422/usr/lib64 -Wl,-rpath-link,/xen422/usr/lib64" \
       make -C /t/vchan -f Makefile.linux libvchan-xen.so >/tmp/b.log 2>&1; then r=OK; else r=FAIL; fi
  echo "BUILD xen-4.22.0 $ref ($(git -C /src rev-parse --short=12 "$ref")): $r; defines: $(grep -o -- '-DHAVE_[A-Z_]*' /tmp/b.log | sort -u | tr '\n' ' ')"
  [ $r = OK ] || tail -20 /tmp/b.log
done
