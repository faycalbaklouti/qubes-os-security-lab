#!/bin/bash
set -uo pipefail
NAME=${1:-x02-dbg}; PORT=${2:-22554}
R=/srv/qubes-lab/runs/completion-20261212/XL-055
KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
SSH="ssh -i $KEY -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=3 -o ServerAliveCountMax=2 -p $PORT <email>"
SCP="scp -i $KEY -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -P $PORT"
QMP="/tmp/xl055-vm/$NAME/qmp.sock"
OUT="$R/logs/x02-lockdiag.log"
exec > >(tee "$OUT") 2>&1

cleanup() {
  cp "/tmp/xl055-vm/$NAME/serial.log" "$R/logs/x02-lockdiag-serial.log" 2>/dev/null || true
  cp "/tmp/xl055-vm/$NAME/info" "$R/logs/x02-lockdiag.info" 2>/dev/null || true
  /tmp/xl055-vm/stop.sh "$NAME" 2>/dev/null || true
}
trap cleanup EXIT

echo "=== X44-0147R-02 lock-invariant verification (xen44 debug) utc=$(date -u +%FT%TZ) ==="
/tmp/xl055-vm/boot.sh "$NAME" debug "$PORT" "iommu=force,verbose"
$SCP /tmp/xl055-vm/x02_lockdiag.py /tmp/xl055-vm/x02_map_probe.py /tmp/xl055-vm/restore_msi.c <email>:/root/

echo "=== Step 1: Build diagnostic-logging xen44 debug hypervisor (Phase A) ==="
OLD_BOOT=$($SSH "cat /proc/sys/kernel/random/boot_id")
$SSH bash -s <<'REMOTE_BUILD_A'
set -euo pipefail
echo "stock_dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(release|xen_version|xen_commandline|virt_caps|cc_compiler|build_id)'
xl dmesg | grep -m1 'Xen version'
gcc -O2 -Wall -o /root/restore_msi /root/restore_msi.c
chmod +x /root/x02_lockdiag.py /root/x02_map_probe.py

# Build persistent guest images in /root/ (survive reboot!)
mkdir -p /root/xl055
R=/tmp/xhciroot
rm -rf "$R"
mkdir -p "$R"/{bin,sbin,lib,lib64,usr/bin,usr/lib,proc,sys,dev,etc,modules}
cp -L /lib64/ld-linux-x86-64.so.2 "$R/lib64/ld-linux-x86-64.so.2"
copy_bin() {
  local b=$(command -v "$1")
  cp -L "$b" "$R/bin/$(basename "$b")"
  ldd "$b" | awk '/=> \//{print $3} /^\//{print $1}' | while read -r lib; do
    mkdir -p "$R$(dirname "$lib")"
    cp -Ln "$lib" "$R$lib" 2>/dev/null || true
  done
}
for b in dash ls cat sleep mount insmod grep lspci setpci tr; do copy_bin "$b"; done
ln -sf /bin/dash "$R/bin/sh"
MODLIST=""
for mod in usb-common usbcore xhci-hcd xhci-pci hid usbhid; do
  p=$(modinfo -n "$mod" 2>/dev/null || true)
  if [ -n "$p" ] && [ -f "$p" ]; then
    base=$(basename "$p" .xz)
    xzcat "$p" > "$R/modules/$base"
    MODLIST="$MODLIST $base"
  fi
done
cat > "$R/init" <<INIT
#!/bin/sh
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
for m in $MODLIST; do insmod /modules/\$m 2>&1 || true; done
sleep 2
echo "XHCI_READY"
while true; do
  sleep 2
  echo "INT_POLL: \$(grep -i xhci /proc/interrupts | tr '\n' ';')"
done
INIT
chmod +x "$R/init"
(cd "$R" && find . | cpio -o -H newc --quiet | gzip -1 > /root/xl055/hvm02.cpio.gz)

cat > /root/xl055/hvm02.cfg <<'CFG'
name = "hvm02"
type = "hvm"
vcpus = 2
memory = 512
kernel = "/boot/vmlinuz-6.12.122+deb13-amd64"
ramdisk = "/root/xl055/hvm02.cpio.gz"
cmdline = "console=ttyS0,115200n8 rdinit=/init quiet"
serial = "file:/tmp/hvm02-serial.log"
pci = [ "0000:00:05.0", "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG

P=/tmp/pv02
rm -rf "$P"
mkdir -p "$P"/{bin,sbin,lib,lib64,usr/bin,usr/lib,proc,sys,dev,etc,modules}
cp -L /lib64/ld-linux-x86-64.so.2 "$P/lib64/ld-linux-x86-64.so.2"
copy_bin2() {
  local b=$(command -v "$1")
  cp -L "$b" "$P/bin/$(basename "$b")"
  ldd "$b" | awk '/=> \//{print $3} /^\//{print $1}' | while read -r lib; do
    mkdir -p "$P$(dirname "$lib")"
    cp -Ln "$lib" "$P$lib" 2>/dev/null || true
  done
}
for b in dash ls cat sleep mount insmod setpci lspci; do copy_bin2 "$b"; done
ln -sf /bin/dash "$P/bin/sh"
xzcat /lib/modules/$(uname -r)/kernel/drivers/pci/xen-pcifront.ko.xz > "$P/modules/xen-pcifront.ko"
cat > "$P/init" <<'INIT'
#!/bin/sh
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
insmod /modules/xen-pcifront.ko 2>&1 || true
sleep 2
setpci -s 0000:00:00.0 72.w=4009
setpci -s 0000:00:00.0 72.w=0009
echo "PV02_PCIFRONT_WRITES_DONE"
sleep 15
INIT
chmod +x "$P/init"
(cd "$P" && find . | cpio -o -H newc --quiet | gzip -1 > /root/xl055/pv02.cpio.gz)

cat > /root/xl055/pv02.cfg <<'CFG'
name = "pv02"
type = "pv"
vcpus = 2
memory = 256
kernel = "/boot/vmlinuz-6.12.122+deb13-amd64"
ramdisk = "/root/xl055/pv02.cpio.gz"
cmdline = "console=hvc0 rdinit=/init quiet"
pci = [ "0000:00:06.0,permissive=0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG

cp /usr/src/xen-4.22.0/xen/arch/x86/msi.c /usr/src/xen-4.22.0/xen/arch/x86/msi.c.orig
python3 /root/x02_lockdiag.py /usr/src/xen-4.22.0/xen/arch/x86/msi.c log
make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/debug -j4
cp /usr/src/xen-build/debug/xen.gz /boot/xen-4.22.0~debug.gz
cp /usr/src/xen-build/debug/xen-syms /usr/lib/debug/xen-syms-4.22.0~debug
cp /usr/src/xen-build/debug/xen-syms.map /usr/lib/debug/xen-syms-4.22.0~debug.map
grub-reboot xen-debug
sync
echo "BUILD_A_OK"
REMOTE_BUILD_A
[ $? -eq 0 ] || { echo "BUILD_A_FAILED"; exit 1; }

$SSH "nohup sh -c 'sleep 1; reboot' >/dev/null 2>&1 &" || true
sleep 5
for i in $(seq 1 90); do
  NEW_BOOT=$($SSH "cat /proc/sys/kernel/random/boot_id 2>/dev/null" 2>/dev/null || true)
  if [ -n "$NEW_BOOT" ] && [ "$NEW_BOOT" != "$OLD_BOOT" ]; then
    echo "REBOOTED_PHASE_A boot_id=$NEW_BOOT (t=$((i*2))s)"
    OLD_BOOT="$NEW_BOOT"
    break
  fi
  sleep 2
done

$SSH bash -s <<'REMOTE_PREP_A'
set -euo pipefail
echo "phaseA_dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(xen_version|virt_caps|build_id)'
xl dmesg | grep -m1 'Xen version'
modprobe xen-pciback
for bdf in 0000:00:04.0 0000:00:05.0 0000:00:06.0; do xl pci-assignable-add "$bdf"; done
echo "0000:00:06.0" > /sys/bus/pci/drivers/pciback/allow_interrupt_control
REMOTE_PREP_A

for run in 1 2 3; do
  echo "============================================================"
  echo "=== X44-0147R-02 PHASE A RUN $run (lock-state observation) ==="
  echo "============================================================"
  $SSH "RUN=$run bash -s" <<'REMOTE_RUN_A'
set -euo pipefail
xl destroy hvm02 2>/dev/null || true
xl destroy pv02 2>/dev/null || true
rm -f /tmp/hvm02-serial.log /var/log/xen/console/guest-pv02.log
xl dmesg -c >/dev/null

xl create /root/xl055/hvm02.cfg
for i in $(seq 1 25); do grep -q "XHCI_READY" /tmp/hvm02-serial.log 2>/dev/null && break; sleep 1; done
domid=$(xl domid hvm02)

xl debug-key M; sleep 1
inuse_irq=$(xl dmesg | sed -n 's/.*MSI-X *\([0-9][0-9]*\) vec=.*/\1/p' | head -n 1)
# Probe physdev_map_pirq error path (msi_capability_init + msi_free_irq) on 00:04.0 (e1000e, no active MSI-X so clean across all 3 runs!)
echo "Run $RUN: hvm02 domid=$domid, probing physdev_map_pirq error path with inuse_irq=$inuse_irq on 00:04.0"
/root/x02_map_probe.py "$domid" "$inuse_irq" 0x20

/root/restore_msi 0 5 0
setpci -s 00:05.0 92.w=800f

xl create /root/xl055/pv02.cfg
echo "0000:00:06.0" > /sys/bus/pci/drivers/pciback/allow_interrupt_control 2>/dev/null || true
for i in $(seq 1 20); do grep -q "PV02_PCIFRONT_WRITES_DONE" /var/log/xen/console/guest-pv02.log 2>/dev/null && break; sleep 0.5; done
echo "--- pv02 pcifront console ---"
cat /var/log/xen/console/guest-pv02.log | grep -E "PV02|pcifront" | tail -n 5 || true
xl destroy pv02
REMOTE_RUN_A

  if [ "$run" = "1" ]; then
    echo "--- Normal-use check: QMP usb-tablet hotplug on hvm02 00:05.0 ---"
    python3 /tmp/xl055-vm/qmp_cmd.py "$QMP" '{"execute":"device_add","arguments":{"driver":"usb-tablet","bus":"ptxhci.0","id":"tab02"}}'
    sleep 3
    $SSH "tail -n 3 /tmp/hvm02-serial.log"
    python3 /tmp/xl055-vm/qmp_cmd.py "$QMP" '{"execute":"device_del","arguments":{"id":"tab02"}}'
    sleep 1
  fi

  $SSH bash -s <<'REMOTE_DUMP_A'
set -euo pipefail
xl destroy hvm02
sleep 1
echo "--- XL055_LOCK lines observed in xl dmesg ---"
xl dmesg | grep "XL055_LOCK" | head -n 55
REMOTE_DUMP_A
done

echo "=== Step 2: Phase B - VERIFY.md find_msi_entry() lock ASSERT (3 runs, guest dom=1) ==="
$SSH bash -s <<'REMOTE_BUILD_B'
set -euo pipefail
cp /usr/src/xen-4.22.0/xen/arch/x86/msi.c.orig /usr/src/xen-4.22.0/xen/arch/x86/msi.c
python3 /root/x02_lockdiag.py /usr/src/xen-4.22.0/xen/arch/x86/msi.c assert
make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/debug -j4
cp /usr/src/xen-build/debug/xen.gz /boot/xen-4.22.0~debug.gz
cp /usr/src/xen-build/debug/xen-syms /usr/lib/debug/xen-syms-4.22.0~debug
cp /usr/src/xen-build/debug/xen-syms.map /usr/lib/debug/xen-syms-4.22.0~debug.map
grub-reboot xen-debug
sync
echo "BUILD_B_OK"
REMOTE_BUILD_B
[ $? -eq 0 ] || { echo "BUILD_B_FAILED"; exit 1; }

# Only assert for real guest domids (< 32752 = DOMID_FIRST_RESERVED) so xl pci-assignable-add (DOMID_IO=32753) doesn't trip before hvm02 boots!
$SSH bash -s <<'REMOTE_PATCH_B2'
set -euo pipefail
sed -i 's/dev->domain->domain_id > 0/dev->domain->domain_id > 0 \&\& dev->domain->domain_id < 32752/' /usr/src/xen-4.22.0/xen/arch/x86/msi.c
make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/debug -j4 >/dev/null
cp /usr/src/xen-build/debug/xen.gz /boot/xen-4.22.0~debug.gz
cp /usr/src/xen-build/debug/xen-syms /usr/lib/debug/xen-syms-4.22.0~debug
cp /usr/src/xen-build/debug/xen-syms.map /usr/lib/debug/xen-syms-4.22.0~debug.map
grub-reboot xen-debug
sync
REMOTE_PATCH_B2

for brun in 1 2 3; do
  echo "============================================================"
  echo "=== X44-0147R-02 PHASE B ASSERT RUN $brun ==="
  echo "============================================================"
  if [ "$brun" = "1" ]; then
    $SSH "nohup sh -c 'sleep 1; reboot' >/dev/null 2>&1 &" || true
  else
    python3 /tmp/xl055-vm/qmp_cmd.py "$QMP" '{"execute":"system_reset"}'
  fi
  sleep 5
  for i in $(seq 1 90); do
    NEW_BOOT=$($SSH "cat /proc/sys/kernel/random/boot_id 2>/dev/null" 2>/dev/null || true)
    if [ -n "$NEW_BOOT" ] && [ "$NEW_BOOT" != "$OLD_BOOT" ]; then
      echo "REBOOTED_PHASE_B_$brun boot_id=$NEW_BOOT (t=$((i*2))s)"
      OLD_BOOT="$NEW_BOOT"
      break
    fi
    sleep 2
  done

  $SSH bash -s <<'REMOTE_RUN_B'
set -uo pipefail
echo "phaseB_dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(xen_version|build_id)'
modprobe xen-pciback
xl pci-assignable-add 0000:00:04.0
xl pci-assignable-add 0000:00:05.0
echo ">>> Creating hvm02 (expect find_msi_entry ASSERT to fire on first pci_msi_conf_write_intercept walk for dom=1)..."
xl create /root/xl055/hvm02.cfg
echo "IF_ALIVE_WAIT_XHCI"
for i in $(seq 1 15); do grep -q "XHCI_READY" /tmp/hvm02-serial.log 2>/dev/null && break; sleep 1; done
setpci -s 00:05.0 92.w=800f
echo "SURVIVED_PHASE_B"
REMOTE_RUN_B
  echo "PHASE_B_${brun}_SSH_RC=$?"
  sleep 2
  echo "=== Phase B run $brun serial.log decisive lines ==="
  grep -a -n -B 3 -A 25 -E 'XL055_LOCK site=find_msi_entry|Assertion|Panic on CPU|find_msi_entry|pci_msi_conf_write_intercept' "/tmp/xl055-vm/$NAME/serial.log" | tail -n 55
done
echo "X02_ALL_DONE"
