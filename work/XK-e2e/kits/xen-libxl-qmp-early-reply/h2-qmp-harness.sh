set -u
W=/w
T=$W/xen-tools
H=$W/harness/qmp
mkdir -p $H/run
cp /w/harness-src/test_libxl_qmp_01_real.c /w/harness-src/test_libxl_qmp_poll.c $H/
sed -i "s#/srv/qubes-lab/runs/wave2-extra-31/work/qmpd-%d#$H/run/q-%d#" $H/test_libxl_qmp_01_real.c
SAN="-fsanitize=address,undefined -fno-omit-frame-pointer -g"
build_variant() {
  v=$1
  make -C $T/tools/libs/light clean >/dev/null 2>&1
  make -C $T/tools/libs/light -j8 EXTRA_CFLAGS_XEN_TOOLS="$SAN" libxenlight.a > $H/build-libxl-$v.log 2>&1 || { echo "LIBXL_BUILD_FAILED $v"; tail -20 $H/build-libxl-$v.log; return 1; }
  grep -c -- "-fsanitize=address" $H/build-libxl-$v.log | sed "s/^/$v: objects compiled with ASan: /"
  I="-I$T/tools/include -I$T/tools/libs/light -I$T/tools/libs/light/../../../tools/include -include $T/tools/config.h -D__XEN_TOOLS__"
  WR="-Wl,--wrap=xc_interface_open,--wrap=xc_interface_close,--wrap=xs_open,--wrap=xs_close,--wrap=libxl__ev_slowlock_lock,--wrap=libxl__ev_slowlock_dispose,--wrap=libxl__run_dir_path"
  L=""
  for d in toollog evtchn toolcore ctrl store hypfs guest call foreignmemory devicemodel gnttab; do
    L="$L -L$T/tools/libs/$d -Wl,-rpath,$T/tools/libs/$d"
  done
  gcc $SAN -std=gnu99 -Wall -Werror -Wno-unused-parameter $I -o $H/test-$v \
    $H/test_libxl_qmp_01_real.c $H/test_libxl_qmp_poll.c $T/tools/libs/light/libxenlight.a $WR $L \
    -lxenguest -lxenhypfs -lxenstore -lxenctrl -lxentoolcore -lxenevtchn -lxentoollog -lxencall -lxenforeignmemory -lxendevicemodel -lxengnttab \
    -lnl-route-3 -lnl-3 -luuid -lyajl -lutil -lrt -ldl -lpthread -lz -llzma -lbz2 -lzstd > $H/link-$v.log 2>&1 || { echo "LINK_FAILED $v"; tail -30 $H/link-$v.log; return 1; }
  echo "== run $v (libxl_qmp.c sha256 $(sha256sum $T/tools/libs/light/libxl_qmp.c | cut -c1-16))"
  ASAN_OPTIONS=detect_leaks=0 $H/test-$v
  echo "exit=$?"
}
cd $T
cp tools/libs/light/libxl_qmp.c $H/libxl_qmp.c.orig
build_variant pre
python3 /w/h2-qmp-fix.py
build_variant post
diff -u $H/libxl_qmp.c.orig tools/libs/light/libxl_qmp.c > $H/fix.diff; cat $H/fix.diff
cp $H/libxl_qmp.c.orig tools/libs/light/libxl_qmp.c
