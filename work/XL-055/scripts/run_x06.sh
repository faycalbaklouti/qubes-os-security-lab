#!/bin/bash
set -uo pipefail
NAME=$1; BUILD=$2; PORT=$3; PREFIX=$4; DO_NORM=${5:-0}
R=/srv/qubes-lab/runs/completion-20261212/XL-055
KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
SSH="ssh -i $KEY -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=3 -o ServerAliveCountMax=2 -p $PORT <email>"
SCP="scp -i $KEY -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -P $PORT"
OUT="$R/logs/${PREFIX}.log"
exec > >(tee "$OUT") 2>&1

cleanup() {
  cp "/tmp/xl055-vm/$NAME/serial.log" "$R/logs/${PREFIX}-serial.log" 2>/dev/null || true
  cp "/tmp/xl055-vm/$NAME/info" "$R/logs/${PREFIX}.info" 2>/dev/null || true
  /tmp/xl055-vm/stop.sh "$NAME" 2>/dev/null || true
}
trap cleanup EXIT

echo "=== X44-0147R-06 $PREFIX (build=$BUILD port=$PORT) utc=$(date -u +%FT%TZ) ==="
/tmp/xl055-vm/boot.sh "$NAME" "$BUILD" "$PORT" "iommu=force,verbose"
$SCP /tmp/xl055-vm/restore_msi.c /tmp/xl055-vm/hvm_msi_mix.c <email>:/root/

$SSH "BUILD=$BUILD DO_NORM=$DO_NORM bash -s" <<'REMOTE'
set -uo pipefail
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(release|xen_version|xen_commandline|virt_caps|cc_compiler|build_id)'
xl dmesg | grep -m1 'Xen version'
gcc -O2 -Wall -o /root/restore_msi /root/restore_msi.c
gcc -O2 -Wall -o /root/hvm_msi_mix /root/hvm_msi_mix.c

# Build tiny HVM initramfs
R=/tmp/hvmroot
rm -rf "$R"
mkdir -p "$R"/{bin,sbin,lib,lib64,usr/bin,usr/lib,proc,sys,dev,etc}
cp -L /lib64/ld-linux-x86-64.so.2 "$R/lib64/ld-linux-x86-64.so.2"
copy_bin() {
  local b=$(command -v "$1")
  cp -L "$b" "$R/bin/$(basename "$b")"
  ldd "$b" | awk '/=> \//{print $3} /^\//{print $1}' | while read -r lib; do
    mkdir -p "$R$(dirname "$lib")"
    cp -Ln "$lib" "$R$lib" 2>/dev/null || true
  done
}
for b in dash ls cat sleep mount setpci lspci /root/hvm_msi_mix; do
  copy_bin "$b"
done
ln -sf /bin/dash "$R/bin/sh"
cat > "$R/init" <<'INIT'
#!/bin/sh
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
MODE=mix
for arg in $(cat /proc/cmdline); do
  case "$arg" in xl055_mode=*) MODE="${arg#xl055_mode=}" ;; esac
done
BDF=""
for d in /sys/bus/pci/devices/*; do
  if [ "$(cat $d/vendor 2>/dev/null)" = "0x8086" ] && [ "$(cat $d/device 2>/dev/null)" = "0x10d3" ]; then
    BDF=${d##*/}
  fi
done
echo "HVM_BOOT mode=$MODE BDF=$BDF"
if [ -n "$BDF" ]; then
  /bin/hvm_msi_mix "$BDF" 0xd0 0xa0 3 0 "$MODE"
  echo "HVM_SETUP_DONE mode=$MODE"
else
  echo "HVM_NO_DEVICE"
fi
sleep 120
INIT
chmod +x "$R/init"
(cd "$R" && find . | cpio -o -H newc --quiet | gzip -1 > /tmp/hvm06.cpio.gz)

modprobe xen-pciback
xl pci-assignable-add 0000:00:04.0

run_guest() {
  local mode=$1
  xl destroy hvm06 2>/dev/null || true
  rm -f /tmp/hvm06-serial.log
  cat > /tmp/hvm06.cfg <<CFG
name = "hvm06"
type = "hvm"
vcpus = 2
memory = 512
kernel = "/boot/vmlinuz-6.12.122+deb13-amd64"
ramdisk = "/tmp/hvm06.cpio.gz"
cmdline = "console=ttyS0,115200n8 rdinit=/init quiet xl055_mode=${mode}"
serial = "file:/tmp/hvm06-serial.log"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
  xl create /tmp/hvm06.cfg
  for i in $(seq 1 25); do
    grep -qE "HVM_SETUP_DONE|HVM_NO_DEVICE" /tmp/hvm06-serial.log 2>/dev/null && break
    sleep 1
  done
  cat /tmp/hvm06-serial.log 2>/dev/null || true
}

if [ "$DO_NORM" = "1" ]; then
  echo "--- NORMAL-USE CHECK ($BUILD): MSI-X only + restore_msi ---"
  xl dmesg -c >/dev/null
  run_guest msix_only
  xl debug-key M; xl debug-key Q; sleep 1
  xl dmesg | grep -E '0000:00:04\.0|MSI-X +[0-9]+|MSI +[0-9]+|already in use' | tail -n 20
  echo "NORMAL before restore: CMD=$(setpci -s 00:04.0 04.w) MSI=$(setpci -s 00:04.0 d2.w) MSIX=$(setpci -s 00:04.0 a2.w)"
  /root/restore_msi 0 4 0
  echo "NORMAL after restore (decode ON): CMD=$(setpci -s 00:04.0 04.w) MSI=$(setpci -s 00:04.0 d2.w) MSIX=$(setpci -s 00:04.0 a2.w)"
  OLDCMD=$(setpci -s 00:04.0 04.w)
  setpci -s 00:04.0 04.w=0004
  /root/restore_msi 0 4 0 || true
  setpci -s 00:04.0 04.w=$OLDCMD
  xl destroy hvm06
  echo "NORMAL_CHECK_DONE"
fi

echo "--- MIXED LIST TEST ($BUILD): MSI then MSI-X via stock qemu-xen ---"
xl dmesg -c >/dev/null
run_guest mix
xl debug-key M; xl debug-key Q; sleep 1
xl dmesg | grep -E '0000:00:04\.0|MSI-X +[0-9]+|MSI +[0-9]+|already in use' | tail -n 25
echo "MIX before restore: CMD=$(setpci -s 00:04.0 04.w) MSI=$(setpci -s 00:04.0 d2.w) MSIX=$(setpci -s 00:04.0 a2.w)"

if [ "$BUILD" = "release" ]; then
  # Subcase A: decode ON, set MASKALL=1 before restore to prove MASKALL is overwritten/cleared too!
  setpci -s 00:04.0 a2.w=c004
  echo "RELEASE SUBCASE A (decode ON, MASKALL set first): before restore MSI=$(setpci -s 00:04.0 d2.w) MSIX=$(setpci -s 00:04.0 a2.w)"
  /root/restore_msi 0 4 0
  echo "RELEASE SUBCASE A after restore: MSI=$(setpci -s 00:04.0 d2.w) MSIX=$(setpci -s 00:04.0 a2.w)"
  # Subcase B: decode OFF -> expect BUG() at arch/x86/msi.c:1404!
  setpci -s 00:04.0 04.w=0004
  echo "RELEASE SUBCASE B (decode OFF): CMD=$(setpci -s 00:04.0 04.w) -> calling restore_msi (expect BUG at msi.c:1404)..."
  /root/restore_msi 0 4 0
  echo "UNEXPECTED_SURVIVED_RELEASE_SUBCASE_B"
else
  echo "DEBUG: calling restore_msi (expect Assertion at msi.c:1373)..."
  /root/restore_msi 0 4 0
  echo "UNEXPECTED_SURVIVED_DEBUG"
fi
REMOTE
echo "SSH_RC=$?"
sleep 2
echo "=== serial.log decisive crash lines ==="
grep -a -n -B 3 -A 35 -E 'Assertion|Xen BUG at|Panic on CPU' "/tmp/xl055-vm/$NAME/serial.log" | tail -n 55
