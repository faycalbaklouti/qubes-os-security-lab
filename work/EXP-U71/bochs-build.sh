#!/bin/sh
set -eu
D=/srv/qubes-lab/runs/completion-20261212/EXP-U71/bochs-work
mkdir -p "$D"
cd "$D"
if [ ! -d Bochs ]; then
  git clone -q --depth 1 https://github.com/bochs-emu/Bochs
fi
cd Bochs/bochs
echo "bochs $(git log -1 --format='%H %ad' --date=short) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
if [ ! -x "$D/inst/bin/bochs" ]; then
  ./configure --prefix="$D/inst" --enable-x86-64 --enable-cpu-level=6 --enable-avx --enable-evex \
      --enable-fred --enable-cet --enable-protection-keys --enable-long-phy-address \
      --enable-all-optimizations --enable-pci --enable-monitor-mwait --with-nogui \
      --disable-plugins --disable-debugger --disable-docbook >"$D/configure.log" 2>&1
  grep -E 'define BX_SUPPORT_(FRED|CET|AVX|EVEX) ' config.h
  nice -n 10 make -j12 >"$D/make.log" 2>&1 || { tail -n 30 "$D/make.log"; echo BOCHS-BUILD-FAILED; exit 1; }
  make install >"$D/install.log" 2>&1 || { tail -n 20 "$D/install.log"; echo BOCHS-BUILD-FAILED; exit 1; }
fi
ls -la "$D/inst/bin/bochs" "$D/inst/share/bochs/BIOS-bochs-latest"
echo BOCHS-BUILD-DONE
