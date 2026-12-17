#!/bin/bash
# LX-01: effective preemption model of the shipped 6.12.122 and 6.18.68 builds,
# read from the signed packages' /boot/config and the VM default kernel options.
set -euo pipefail
W=/srv/lanes/ENTRY-UPDATES-20261217/scratch/lx01cfg
rm -rf "$W" && mkdir -p "$W" && cd "$W"
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
BASE=https://yum.qubes-os.org/r4.3/current-testing/host/fc41/rpm
cp ../lx01/key.asc key.asc
mkdir db && rpmkeys --dbpath "$W/db" --import key.asc
for p in kernel-612-6.12.122-1.qubes.fc41.x86_64.rpm kernel-6.18.68-1.qubes.fc41.x86_64.rpm \
         kernel-612-qubes-vm-6.12.122-1.qubes.fc41.x86_64.rpm kernel-qubes-vm-6.18.68-1.qubes.fc41.x86_64.rpm; do
  echo "===== $p"
  curl -fsS --max-time 300 -o "$p" "$BASE/$p"
  echo "sha256 $(sha256sum "$p" | cut -d' ' -f1)"
  LC_ALL=C rpmkeys --dbpath "$W/db" --define='_pkgverify_level all' -K "$p"
  d=${p%.rpm}; mkdir "$d"
  (cd "$d" && rpm2cpio "../$p" | cpio -idm --quiet '*config-*' '*default-kernelopts*' 2>/dev/null || true)
  find "$d" -type f | sed "s|^$W/||"
  for c in $(find "$d" -type f -name 'config-*'); do
    grep -E '^(CONFIG_PREEMPT=|CONFIG_PREEMPT_VOLUNTARY=|CONFIG_PREEMPT_NONE=|CONFIG_PREEMPT_LAZY=|CONFIG_PREEMPT_RCU=|CONFIG_PREEMPT_DYNAMIC=)|^# CONFIG_PREEMPT(_VOLUNTARY|_NONE|_LAZY)? is not set' "$c" | sed 's/^/  /'
  done
  for o in $(find "$d" -type f -name 'default-kernelopts*'); do
    echo "  kernelopts: $(cat "$o")"
  done
  rm -f "$p"
done
du -sh "$W"
