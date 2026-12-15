#!/bin/bash
# EXP-U42 wave 7: xen-hypervisor %post with xen.efi started from a custom ESP directory (efibootmgr 18), stock/patched/reverted
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U42/scratch
VM=$W/vm
L=$W/logs
echo "WAVE7 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null) date=$(date -u +%FT%TZ)"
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
boot_rpms() {
  WORK=$W S3=off SECBOOT=0 TESTDISK=0 EXTRA_DISK=$W/build/rpms.img LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
  python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "$1_BOOT_RC=$?"
  cp "$VM/com1.log" "$L/$2"
}

echo "=== 17 setup: custom ESP directory \\EFI\\qubes-direct with Xen 4.19.5 and its own xen.cfg, plus an NVRAM entry for it ==="
stop_vm
cp "$VM/u42-ready2.qcow2" "$VM/u42.qcow2"
cp "$VM/OVMF_VARS_4M.ready2.fd" "$VM/OVMF_VARS_4M.fd"
boot_rpms SPEC_SETUP 17-setup-com1.log
python3 "$W/bin/u42-d0.py" "$VM" 240 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
KVER=$(uname -r)
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$KVER"
rpm -q xen-hypervisor efibootmgr
cp -f /boot/efi/EFI/qubes/xen-4.19.5.efi /root/xen-4.19.5.efi
mkdir -p /boot/efi/EFI/qubes-direct
cp -f /boot/efi/EFI/qubes/xen-4.19.5.efi /boot/efi/EFI/qubes-direct/xen.efi
cp -f "/boot/vmlinuz-$KVER" "/boot/initramfs-$KVER.img" /boot/efi/EFI/qubes-direct/
cat > /boot/efi/EFI/qubes-direct/xen.cfg <<EOF
[global]
default=$KVER

[$KVER]
options=console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off
kernel=vmlinuz-$KVER root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles
ramdisk=initramfs-$KVER.img
EOF
efibootmgr -c -d /dev/nvme0n1 -p 1 -L "Qubes Direct Custom" -l '\EFI\qubes-direct\xen.efi' | grep -E 'BootOrder|Qubes Direct Custom'
sha256sum /root/xen-4.19.5.efi /boot/efi/EFI/qubes-direct/xen.efi
DOM0
wait_off

echo "=== 17 ARM 1 (STOCK %post): started from \\EFI\\qubes-direct\\xen.efi, upgrade xen-hypervisor 4.19.5-2 -> 4.19.6-7 ==="
boot_rpms SPEC_ARM1 17a-custom-dir-before-upgrade-com1.log
python3 "$W/bin/u42-d0.py" "$VM" 400 - <<'DOM0'
set -eu
trap 'umount /mnt/rpms 2>/dev/null || true; sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
efibootmgr -v | grep -E '^BootCurrent|Qubes Direct Custom'
xl info | grep -E 'xen_version|xen_extra'
mkdir -p /mnt/rpms
mount -o ro LABEL=U42_RPMS /mnt/rpms
rpm -qp --qf '%{POSTIN}\n' /mnt/rpms/xen-hypervisor-4.19.6-7.fc41.x86_64.rpm > /root/xen-post.stock.sh
echo "=== EFI_DIR as computed by the shipped %post awk on this efibootmgr 18 output ==="
sed -n '2,11p' /root/xen-post.stock.sh > /root/xen-post.efidir.sh
printf 'printf "EFI_DIR=[%%s]\\n" "$EFI_DIR"\n' >> /root/xen-post.efidir.sh
bash /root/xen-post.efidir.sh
rpm -Uvh /mnt/rpms/xen-hypervisor-4.19.6-7.fc41.x86_64.rpm || echo "RPM_RC=$?"
echo "=== ESP after the STOCK upgrade ==="
sha256sum /boot/efi/EFI/qubes/xen-4.19.6.efi /boot/efi/EFI/qubes/xen.efi /boot/efi/EFI/qubes-direct/xen.efi /root/xen-4.19.5.efi
DOM0
wait_off

echo "=== 17 ARM 1 reboot: which Xen does the firmware start after the stock upgrade? Then ARM 2 (PATCHED %post) ==="
boot_rpms SPEC_ARM2 17b-custom-dir-after-stock-upgrade-com1.log
python3 "$W/bin/u42-d0.py" "$VM" 400 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
efibootmgr -v | grep -E '^BootCurrent|Qubes Direct Custom'
echo "=== running Xen after the STOCK upgrade (installed: $(rpm -q xen-hypervisor)) ==="
xl info | grep -E 'xen_version|xen_extra'
rpm -q --qf '%{POSTIN}\n' xen-hypervisor > /root/xen-post.installed.sh
cmp /root/xen-post.installed.sh /root/xen-post.stock.sh && echo "INSTALLED_POSTIN_MATCHES_RPM_FILE"
sed -n '4p;10p;11p' /root/xen-post.stock.sh
cat > /root/awk-new.txt <<'AWKNEW'
      /^Boot....\* .*xen\.efi/ {
          if ("Boot" current "*" == $1 && match($0, /\\[^()\t]*\\xen\.efi/)) {
              path = substr($0, RSTART, RLENGTH - length("\\xen.efi"));
              gsub("\\\\", "/", path);
              print path;
          }
AWKNEW
{ sed -n '1,3p' /root/xen-post.stock.sh; cat /root/awk-new.txt; sed -n '11,$p' /root/xen-post.stock.sh; } > /root/xen-post.patched.sh
diff -u /root/xen-post.stock.sh /root/xen-post.patched.sh || true
echo "=== ARM 2: run the PATCHED %post (as for an upgrade, \$1=2) ==="
bash /root/xen-post.patched.sh 2
sha256sum /boot/efi/EFI/qubes/xen-4.19.6.efi /boot/efi/EFI/qubes/xen.efi /boot/efi/EFI/qubes-direct/xen.efi
DOM0
wait_off

echo "=== 17 ARM 2 reboot: which Xen does the firmware start after the PATCHED %post? Then ARM 3 (REVERTED) ==="
boot_rpms SPEC_ARM3 17c-custom-dir-after-patched-post-com1.log
python3 "$W/bin/u42-d0.py" "$VM" 400 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
efibootmgr -v | grep -E '^BootCurrent|Qubes Direct Custom'
echo "=== running Xen after the PATCHED %post ==="
xl info | grep -E 'xen_version|xen_extra'
echo "=== ARM 3: put Xen 4.19.5 back into \\EFI\\qubes-direct and run the STOCK %post again ==="
cp -f /root/xen-4.19.5.efi /boot/efi/EFI/qubes-direct/xen.efi
bash /root/xen-post.stock.sh 2
sha256sum /boot/efi/EFI/qubes/xen-4.19.6.efi /boot/efi/EFI/qubes/xen.efi /boot/efi/EFI/qubes-direct/xen.efi /root/xen-4.19.5.efi
DOM0
wait_off

echo "=== 18: OVMF with S3 enabled (ACPI NVS inside the PV dom0 kernel range) and the updated dom0 kernel 6.18.66-2 ==="
stop_vm
cp "$VM/u42-updated.qcow2" "$VM/u42.qcow2"
cp "$VM/OVMF_VARS_4M.updated.fd" "$VM/OVMF_VARS_4M.fd"
WORK=$W S3=on SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; S3RC=$?; echo "S3_ON_61866_RC=$S3RC"
cp "$VM/com1.log" "$L/18-s3-on-61866-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE '\(ACPI NVS\)|Dom0 kernel:|conflicts with E820|Hardware Dom0 halted|Linux version|Kernel command line:' | head -20
if [ "$S3RC" = 0 ]; then
  python3 "$W/bin/u42-d0.py" "$VM" 60 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
uname -r
xl info | grep -E 'xen_version|xen_extra'
xl dmesg | grep -E 'ACPI NVS' | head -5
DOM0
  wait_off
fi
stop_vm
echo "WAVE7_DONE"
