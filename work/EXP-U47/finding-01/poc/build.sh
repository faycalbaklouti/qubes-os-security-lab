
set -euo pipefail
W=/srv/lanes/EXP-U47/w
cd $W
echo "== start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rm -rf build-mastertrim
mkdir build-mastertrim
tar -C build-masterplain --exclude=./build -cf - . | tar -C build-mastertrim -xf -
cd build-mastertrim
patch -p1 --forward --batch < /srv/lanes/EXP-U47/w/dbg/trimdrain/0001-ide-drain-again-for-TRIM-passes-started-during-cancel.diff
mkdir build && cd build
CC=clang CXX=clang++ ../configure --target-list=i386-softmmu --enable-asan --enable-ubsan --disable-werror --disable-docs --disable-tools --disable-guest-agent > ../configure.log 2>&1
nice -n 19 ninja -j8 qemu-system-i386 tests/qtest/ide-test tests/qtest/libqos/libqos.a > ../ninja.log 2>&1 || { tail -30 ../ninja.log; exit 1; }
echo "== mastertrim built $(date -u +%FT%TZ)"
cd $W/build-masterplain/build
nice -n 19 ninja -j8 tests/qtest/ide-test > ../ninja-idetest.log 2>&1 || { tail -30 ../ninja-idetest.log; exit 1; }
echo "== masterplain ide-test built $(date -u +%FT%TZ)"
