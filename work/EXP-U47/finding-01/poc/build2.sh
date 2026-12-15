
set -euo pipefail
W=/srv/lanes/EXP-U47/w; D=$W/dbg/trimdrain
echo "== start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cd $W
# R4.4 plain build: main2q tree (11.1.3 + main queue + finding-02 + QSTUB-02 fix)
rm -rf build-main2trim; mkdir build-main2trim
tar -C build-main2q --exclude=./build -cf - . | tar -C build-main2trim -xf -
python3 $D/apply_fix.py build-main2trim/hw/ide/core.c
CFG=$(sed -n "s/^exec '..\/configure' //p" build-main2q/build/config.status)
mkdir build-main2trim/build; cd build-main2trim/build
eval "CC=clang CXX=clang++ ../configure $CFG" > ../configure.log 2>&1
nice -n 19 ninja -j8 qemu-system-i386 tests/qtest/ide-test > ../ninja.log 2>&1 || { tail -30 ../ninja.log; exit 1; }
echo "== main2trim built $(date -u +%FT%TZ)"
cd $W
# R4.3 fuzz build: r43f2 tree (9.0.2 + release4.3 queue + tracker fixes + finding-02) with the EXP-U47 harness
rm -rf build-r43f2trim; mkdir build-r43f2trim
tar -C build-r43f2 --exclude=./build -cf - . | tar -C build-r43f2trim -xf -
python3 $D/apply_fix.py build-r43f2trim/hw/ide/core.c
CFG=$(sed -n "s/^exec '..\/configure' //p" build-r43f2/build/config.status)
mkdir build-r43f2trim/build; cd build-r43f2trim/build
eval "CC=clang CXX=clang++ ../configure $CFG" > ../configure.log 2>&1
nice -n 19 ninja -j8 qemu-fuzz-i386 > ../ninja.log 2>&1 || { tail -30 ../ninja.log; exit 1; }
mkdir -p $W/bin/r43f2trim; cp qemu-fuzz-i386 $W/bin/r43f2trim/; cp -a $W/bin/r43f2/pc-bios $W/bin/r43f2trim/
echo "== r43f2trim built $(date -u +%FT%TZ)"
