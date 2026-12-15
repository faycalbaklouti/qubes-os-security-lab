#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U42/scratch
VM=$W/vm
L=$W/logs
stop_vm() {
  if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
    python3 "$W/bin/u42-qmp.py" "$VM/qmp.sock" quit >/dev/null 2>&1 || kill "$(cat "$VM/qemu.pid")" 2>/dev/null || true
    for _ in $(seq 1 20); do kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null || break; sleep 1; done
  fi
}
wait_off() {
  for _ in $(seq 1 60); do kill -0 "$(cat "$VM/qemu.pid" 2>/dev/null || echo 999999)" 2>/dev/null || break; sleep 1; done
  stop_vm
}

echo "=== 13-FIX: EXP-U3 FINDING 01 (90-xen-efi.install + efibootmgr 18) + xen.spec.in ON REAL R4.3.2 DOM0 ==="
stop_vm
cp "$VM/u42-ready2.qcow2" "$VM/u42.qcow2"
cp "$VM/OVMF_VARS_4M.ready2.fd" "$VM/OVMF_VARS_4M.fd"

WORK=$W S3=off SECBOOT=0 TESTDISK=0 EXTRA_DISK=$W/build/rpms.img LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "XENEFI_SETUP_BOOT_RC=$?"
python3 "$W/bin/u42-d0.py" "$VM" 240 - <<'DOM0'
set -eu
trap 'umount /mnt/rpms 2>/dev/null || true; sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
mkdir -p /mnt/rpms
mount -o ro LABEL=U42_RPMS /mnt/rpms
rpm -Uvh /mnt/rpms/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm /mnt/rpms/qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm
KVER=$(uname -r)
cp -f /boot/efi/EFI/qubes/xen-4.19.5.efi /boot/efi/EFI/qubes/xen.efi
cp -f "/boot/vmlinuz-$KVER" /boot/efi/EFI/qubes/
cp -f "/boot/initramfs-$KVER.img" /boot/efi/EFI/qubes/
cat > /boot/efi/EFI/qubes/xen.cfg <<EOF
[global]
default=$KVER

[$KVER]
options=console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off
kernel=vmlinuz-$KVER root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles
ramdisk=initramfs-$KVER.img
EOF
mkdir -p /boot/efi/EFI/qubes-direct
cp -f /boot/efi/EFI/qubes/xen.efi /boot/efi/EFI/qubes/xen.cfg "/boot/vmlinuz-$KVER" "/boot/initramfs-$KVER.img" /boot/efi/EFI/qubes-direct/
efibootmgr -c -d /dev/nvme0n1 -p 1 -L "Qubes Direct Custom" -l '\EFI\qubes-direct\xen.efi'
efibootmgr -c -d /dev/nvme0n1 -p 1 -L "Qubes Direct Xen" -l '\EFI\qubes\xen.efi'
efibootmgr -v | grep -E 'BootCurrent|BootOrder|Qubes'
DOM0
wait_off

echo "--- ARM 1: Direct xen.efi boot + stock 90-xen-efi.install (4.3.26-1) ---"
WORK=$W S3=off SECBOOT=0 TESTDISK=0 EXTRA_DISK=$W/build/rpms.img LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "XENEFI_BOOT1_RC=$?"
cp "$VM/com1.log" "$L/13a-xen-efi-direct-boot-com1.log"
python3 "$W/bin/u42-d0.py" "$VM" 300 - <<'DOM0'
set -eu
trap 'umount /mnt/rpms 2>/dev/null || true; sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== LIVE DIRECT XEN.EFI BOOT ==="
uname -r; xl info | grep -E 'xen_version|xen_extra'
efibootmgr -v | grep -E 'BootCurrent|BootOrder|Qubes'
rpm -q efibootmgr qubes-core-dom0-linux-kernel-install
mount -o ro LABEL=U42_RPMS /mnt/rpms
echo "=== STOCK 90-xen-efi.install: installing kernel-6.18.66-2 ==="
rpm -ivh /mnt/rpms/kernel-modules-6.18.66-2.qubes.fc41.x86_64.rpm /mnt/rpms/kernel-6.18.66-2.qubes.fc41.x86_64.rpm
echo "=== xen.cfg AFTER STOCK INSTALL ==="
cat /boot/efi/EFI/qubes/xen.cfg
ls -la /boot/efi/EFI/qubes/
echo "=== plugin trace with bash -x ==="
bash -x /usr/lib/kernel/install.d/90-xen-efi.install add 6.18.66-2.qubes.fc41.x86_64 /boot/dummy /boot/vmlinuz-6.18.66-2.qubes.fc41.x86_64 2>&1 | head -25
DOM0
wait_off

echo "--- Rebooting after STOCK install (must STILL boot old 6.18.51-1!) ---"
WORK=$W S3=off SECBOOT=0 TESTDISK=0 EXTRA_DISK=$W/build/rpms.img LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "XENEFI_AFTER_STOCK_BOOT_RC=$?"
cp "$VM/com1.log" "$L/13b-xen-efi-after-stock-com1.log"
python3 "$W/bin/u42-d0.py" "$VM" 300 - <<'DOM0'
set -eu
trap 'umount /mnt/rpms 2>/dev/null || true; sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== KERNEL AFTER STOCK UPDATE REBOOT ==="
uname -r
mount -o ro LABEL=U42_RPMS /mnt/rpms
echo "=== ARM 2: Applying EXP-U3-ver patch (with proper gsub(\"\\\\\\\\\", \"/\", path)) to 90-xen-efi.install ==="
cp -a /usr/lib/kernel/install.d/90-xen-efi.install /root/90-xen-efi.install.stock
python3 - <<'PY'
p = "/usr/lib/kernel/install.d/90-xen-efi.install"
s = open(p).read()
old = (
    '            if ("Boot" current "*" == $1) {\n'
    '                sub(".*File\\\\(", "");\n'
    '                sub("\\\\\\\\xen.efi\\\\).*", "");\n'
    '                gsub("\\\\\\\\", "/");\n'
    '                print;\n'
    '            }'
)
new = (
    '            if ("Boot" current "*" == $1 && match($0, /\\\\[^()\\t]*\\\\xen\\.efi/)) {\n'
    '                path = substr($0, RSTART, RLENGTH - length("\\\\xen.efi"));\n'
    '                gsub("\\\\\\\\", "/", path);\n'
    '                print path;\n'
    '            }'
)
assert old in s, "old hunk not found"
open(p, "w").write(s.replace(old, new, 1))
PY
diff -u /root/90-xen-efi.install.stock /usr/lib/kernel/install.d/90-xen-efi.install || true
rpm -e kernel-6.18.66-2.qubes.fc41.x86_64
rpm -ivh /mnt/rpms/kernel-6.18.66-2.qubes.fc41.x86_64.rpm
echo "=== xen.cfg AFTER PATCHED INSTALL ==="
cat /boot/efi/EFI/qubes/xen.cfg
ls -la /boot/efi/EFI/qubes/
DOM0
wait_off

echo "--- Rebooting after PATCHED install (must boot NEW 6.18.66-2!) ---"
WORK=$W S3=off SECBOOT=0 TESTDISK=0 EXTRA_DISK=$W/build/rpms.img LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "XENEFI_AFTER_PATCHED_BOOT_RC=$?"
cp "$VM/com1.log" "$L/13c-xen-efi-after-patched-com1.log"
python3 "$W/bin/u42-d0.py" "$VM" 300 - <<'DOM0'
set -eu
trap 'umount /mnt/rpms 2>/dev/null || true; sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== KERNEL AFTER PATCHED UPDATE REBOOT ==="
uname -r
efibootmgr -v | grep -E 'BootCurrent|Qubes'
mount -o ro LABEL=U42_RPMS /mnt/rpms
echo "=== Testing patched remove of old 6.18.51-1 ==="
rpm -e kernel-6.18.51-1.qubes.fc41.x86_64
cat /boot/efi/EFI/qubes/xen.cfg
ls -la /boot/efi/EFI/qubes/
echo "=== ARM 3 (REVERTED): restoring stock 90-xen-efi.install and testing add ==="
cp -a /root/90-xen-efi.install.stock /usr/lib/kernel/install.d/90-xen-efi.install
rpm -V qubes-core-dom0-linux-kernel-install
/usr/lib/kernel/install.d/90-xen-efi.install add 6.18.51-1.qubes.fc41.x86_64 /boot/dummy /boot/vmlinuz-6.18.66-2.qubes.fc41.x86_64
echo "REVERTED_EXIT=$?"
grep -c '\[6.18.51-1' /boot/efi/EFI/qubes/xen.cfg || true
echo "=== Switching BootNext to custom dir \EFI\qubes-direct\xen.efi to test xen.spec.in %post ==="
CUST_NUM=$(efibootmgr | awk '/Qubes Direct Custom/{gsub(/^Boot|\*$/,"",$1); print $1}')
echo "CUST_NUM=$CUST_NUM"
efibootmgr -n "$CUST_NUM"
efibootmgr -v | grep -E 'BootNext|BootOrder|Qubes'
DOM0
wait_off

echo "--- 13D: Booting custom dir \EFI\qubes-direct\xen.efi and upgrading xen-hypervisor 4.19.5 -> 4.19.6 ---"
WORK=$W S3=off SECBOOT=0 TESTDISK=0 EXTRA_DISK=$W/build/rpms.img LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "XENSPEC_BOOT1_RC=$?"
cp "$VM/com1.log" "$L/13d-xen-direct-custom-com1.log"
python3 "$W/bin/u42-d0.py" "$VM" 240 - <<'DOM0'
set -eu
trap 'umount /mnt/rpms 2>/dev/null || true; sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== BEFORE xen-hypervisor UPGRADE ON CUSTOM DIR ==="
efibootmgr -v | grep -E 'BootCurrent|Qubes Direct Custom'
xl info | grep -E 'xen_version|xen_extra'
sha256sum /boot/efi/EFI/qubes/xen.efi /boot/efi/EFI/qubes-direct/xen.efi
echo "=== Stock xen.spec.in %post awk parse on live efibootmgr 18 ==="
STOCK_DIR=$(efibootmgr -v 2>/dev/null | awk '
      /^BootCurrent:/ { current=$2; }
      /^Boot....\* / {
          if ("Boot" current "*" == $1) {
              sub(".*File\\(", "");
              sub("\\\\xen.efi\\).*", "");
              gsub("\\\\", "/");
              print;
          }
      }')
echo "STOCK_EFI_DIR=[$STOCK_DIR]"
echo "STOCK_DIR_EXISTS=$( [ -n "$STOCK_DIR" -a -d "/boot/efi${STOCK_DIR}" ] && echo yes || echo no )"
FIXED_DIR=$(efibootmgr -v 2>/dev/null | awk '
      /^BootCurrent:/ { current=$2; }
      /^Boot....\* .*xen\.efi/ {
          if ("Boot" current "*" == $1 && match($0, /\\[^()\t]*\\xen\.efi/)) {
              path = substr($0, RSTART, RLENGTH - length("\\xen.efi"));
              gsub("\\\\", "/", path);
              print path;
          }
      }')
echo "FIXED_EFI_DIR=[$FIXED_DIR]"
echo "FIXED_DIR_EXISTS=$( [ -n "$FIXED_DIR" -a -d "/boot/efi${FIXED_DIR}" ] && echo yes || echo no )"
mount -o ro LABEL=U42_RPMS /mnt/rpms
rpm -Uvh /mnt/rpms/xen-hypervisor-4.19.6-7.fc41.x86_64.rpm
echo "=== AFTER STOCK xen-hypervisor UPGRADE ON CUSTOM DIR ==="
sha256sum /boot/efi/EFI/qubes/xen-4.19.6.efi /boot/efi/EFI/qubes/xen.efi /boot/efi/EFI/qubes-direct/xen.efi
echo "=== Check /boot/efi/EFI/qubes/xen.cfg vs /boot/efi/EFI/qubes-direct/xen.cfg ==="
grep -E 'smt=off|gnttab' /boot/efi/EFI/qubes/xen.cfg /boot/efi/EFI/qubes-direct/xen.cfg || true
DOM0
wait_off
echo "WAVE4C13_DONE"
