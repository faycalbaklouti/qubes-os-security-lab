#!/bin/bash
# LX-01: show that the shipped R4.3 VM kernels carry the unfixed
# xenvif_skb_zerocopy_complete() (EXP-U69-01), reading the signed packages only.
set -euo pipefail
W=/srv/lanes/ENTRY-UPDATES-20261217/scratch/lx01
rm -rf "$W" && mkdir -p "$W" && cd "$W"
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
BASE=https://yum.qubes-os.org/r4.3/current-testing/host/fc41/rpm
PKGS="kernel-612-modules-6.12.122-1.qubes.fc41.x86_64.rpm kernel-modules-6.18.68-1.qubes.fc41.x86_64.rpm"
VMPKG=kernel-612-qubes-vm-6.12.122-1.qubes.fc41.x86_64.rpm
scp -q aws:/srv/qubes-lab/repos/qubes-qubes-release/RPM-GPG-KEY-qubes-4.3-primary key.asc 2>/dev/null \
  || ssh aws 'git -C /srv/qubes-lab/repos/qubes-qubes-release show origin/release4.3:RPM-GPG-KEY-qubes-4.3-primary' > key.asc
echo "key sha256 $(sha256sum key.asc | cut -d' ' -f1)"
mkdir db && rpmkeys --dbpath "$W/db" --import key.asc
echo "===== $VMPKG (which modules the VM kernel uses)"
curl -fsS --max-time 300 -o "$VMPKG" "$BASE/$VMPKG"
echo "sha256 $(sha256sum "$VMPKG" | cut -d' ' -f1)"
LC_ALL=C rpmkeys --dbpath "$W/db" --define='_pkgverify_level all' -Kv "$VMPKG"
rpm -qp --requires "$VMPKG" | grep -E '^kernel-modules'
rpm -qp --scripts "$VMPKG" | grep -E 'qubes-prepare-vm-kernel'
for p in $PKGS; do
  echo "===== $p"
  curl -fsS --max-time 300 -o "$p" "$BASE/$p"
  echo "sha256 $(sha256sum "$p" | cut -d' ' -f1)"
  LC_ALL=C rpmkeys --dbpath "$W/db" --define='_pkgverify_level all' -Kv "$p"
  d=${p%.rpm}; mkdir "$d"
  (cd "$d" && rpm2cpio "../$p" | cpio -idm --quiet '*/xen-netback/xen-netback.ko*')
  path=$(find "$d" -name 'xen-netback.ko*' | head -1)
  echo "module: ${path#$W/}"
  case "$path" in
    *.xz) xz -dc "$path" > "$d/xen-netback.ko" ;;
    *.zst) zstd -qdc "$path" > "$d/xen-netback.ko" ;;
    *) cp "$path" "$d/xen-netback.ko" ;;
  esac
  echo "vermagic: $(strings "$d/xen-netback.ko" | grep '^vermagic=' | head -1 || true)"
  objdump -dr --no-show-raw-insn "$d/xen-netback.ko" > "$d/objdump.txt"
  awk '/<xenvif_skb_zerocopy_complete>:/{p=1} p&&/^$/{exit} p' "$d/objdump.txt" > "$d/func.txt"
  rm -f "$d/objdump.txt"
  cat "$d/func.txt"
  echo "-- calls/relocations in the function:"
  grep -oE 'R_X86_64_(PLT32|PC32)[[:space:]]+[A-Za-z0-9_.]+' "$d/func.txt" | sort | uniq -c
  if grep -q '__rcu_read_lock' "$d/func.txt"; then echo "RESULT $p: rcu_read_lock PRESENT (fixed)"; else echo "RESULT $p: no rcu_read_lock around the wake-up (unfixed)"; fi
  grep -qE 'lock[[:space:]]+(decl|subl|addl)' "$d/func.txt" && echo "RESULT $p: atomic decrement present"
  grep -q '__wake_up' "$d/func.txt" && echo "RESULT $p: __wake_up called"
done
rm -f -- *.rpm
rm -rf -- */usr */var */boot 2>/dev/null || true
du -sh "$W"
