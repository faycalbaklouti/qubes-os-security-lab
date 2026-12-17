#!/bin/sh
set -eu
D=/srv/lanes/EXP-U68/live/bochs
mkdir -p "$D"; cd "$D"
[ -d Bochs ] || git clone -q --depth 1 https://github.com/bochs-emu/Bochs
cd Bochs/bochs
echo "bochs $(git log -1 --format='%H %ad' --date=short) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
./configure --prefix="$D/inst" --enable-x86-64 --enable-cpu-level=6 --enable-svm --enable-avx --enable-evex \
    --enable-long-phy-address --enable-all-optimizations --enable-pci --enable-monitor-mwait \
    --with-nogui --disable-plugins --disable-debugger --disable-docbook >"$D/configure.log" 2>&1
grep -E 'define BX_SUPPORT_(SVM|X86_64|AVX) ' config.h
nice -n 10 make -j6 >"$D/make.log" 2>&1 || { grep -m5 error "$D/make.log"; echo BOCHS-BUILD-FAILED; exit 1; }
make install >"$D/install.log" 2>&1
ls "$D/inst/bin/bochs" && ls "$D/inst/share/bochs" | head; ls cpu/cpudb/amd/ 2>/dev/null | head -30
echo BOCHS-BUILD-DONE
