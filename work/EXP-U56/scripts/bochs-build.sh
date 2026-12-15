#!/bin/sh
set -eu
D=/srv/qubes-lab/runs/EXP-U56/bochs
cap=$(sh /srv/e2e/scripts/lab-capacity.sh 4 | tail -1)
echo "$cap"
case "$cap" in "CAPACITY OK"*) ;; *) echo "BOCHS-BUILD-ABORTED no capacity"; exit 3 ;; esac
mkdir -p "$D"
cd "$D"
[ -d Bochs ] || git clone -q --depth 1 https://github.com/bochs-emu/Bochs
cd Bochs/bochs
echo "bochs $(git log -1 --format='%H %ad' --date=short) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
[ -f Makefile ] && make distclean >/dev/null 2>&1 || true
./configure --prefix="$D/inst" --enable-x86-64 --enable-cpu-level=6 --enable-avx --enable-evex \
    --enable-fred --enable-cet --enable-protection-keys --enable-long-phy-address \
    --enable-all-optimizations --enable-pci --enable-monitor-mwait --with-nogui \
    --disable-plugins --disable-debugger --disable-docbook >"$D/configure.log" 2>&1
grep -E 'define BX_SUPPORT_(FRED|CET|AVX|EVEX) ' config.h
nice -n 10 make -j4 >"$D/make.log" 2>&1 || { grep -m5 'error' "$D/make.log"; echo BOCHS-BUILD-FAILED; exit 1; }
make install >"$D/install.log" 2>&1 || { tail -5 "$D/install.log"; echo BOCHS-BUILD-FAILED; exit 1; }
ls -la "$D/inst/bin/bochs" "$D/inst/share/bochs/" | head -20
echo BOCHS-BUILD-DONE
