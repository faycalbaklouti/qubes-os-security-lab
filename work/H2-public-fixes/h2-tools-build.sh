set -x
cd /w/xen-tools
which iasl gcc make python3 bison flex
./configure --prefix=/usr --disable-stubdom --disable-docs --disable-qemu-traditional \
  --disable-rombios --disable-seabios --disable-ipxe --disable-ovmf --disable-golang \
  --disable-ocamltools --disable-pvshim --with-system-qemu=/bin/true \
  --disable-xen > /w/logs/tools-configure.log 2>&1 || { echo CONFIGURE_FAILED; tail -30 /w/logs/tools-configure.log; exit 1; }
grep -E "HAVE_LIBJSONC|HAVE_LIBYAJL" tools/config.h
make -C tools/include -j8 > /w/logs/tools-include.log 2>&1 || { echo INCLUDE_FAILED; tail -30 /w/logs/tools-include.log; exit 1; }
make -C tools/libs -j8 > /w/logs/tools-libs.log 2>&1 || { echo LIBS_FAILED; tail -40 /w/logs/tools-libs.log; exit 1; }
ls -la tools/libs/light/libxenlight.so* tools/libs/light/libxenlight.a
echo TOOLS_OK
