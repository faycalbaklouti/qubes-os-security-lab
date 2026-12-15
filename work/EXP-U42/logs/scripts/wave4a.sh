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
reset_disk() {
  stop_vm
  cp "$VM/u42-ready2.qcow2" "$VM/u42.qcow2"
  cp "$VM/OVMF_VARS_4M.ready2.fd" "$VM/OVMF_VARS_4M.fd"
}

echo "=== 06: S3=on Linux 6.18.51 E820 confirmation ==="
reset_disk
WORK=$W S3=on SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 90; echo "S3_ON_RC=$?"
cp "$VM/com1.log" "$L/06-s3-on-618-e820-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE 'ACPI NVS|Dom0 kernel|conflicts with E820|Hardware Dom0 halted' | head -15
stop_vm

echo "=== 07: L-01 ARM 1 (BEFORE: stock UEFI NVMe initramfs + TESTDISK=1) ==="
reset_disk
WORK=$W S3=off SECBOOT=0 TESTDISK=1 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "L01_BEFORE_RC=$?"
sleep 4
cp "$VM/com1.log" "$L/07-l01-before-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|U42-L01-|Switching root|Switch Root|qubes_dom0|lvm|cryptsetup' | tail -30
stop_vm

echo "=== 08: L-01 ARM 2 (AFTER: embed /etc/lvm/devices/system.devices in UEFI initramfs) ==="
reset_disk
WORK=$W S3=off SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "L01_PREP_RC=$?"
python3 "$W/bin/u42-d0.py" "$VM" 180 - <<'DOM0'
set -eu
F=/usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
cp -a "$F" /root/module-setup.sh.stock
cat > "$F" <<'MODEOF'
#!/bin/bash --
check () { :; }
install () {
    inst /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
    inst /usr/lib/udev/rules.d/12-qubes-ignore-lvm-devices.rules
    inst /usr/lib/udev/rules.d/99z-qubes-mark-ready.rules
    if [[ $hostonly && -r /etc/lvm/devices/system.devices ]]; then
        inst /etc/lvm/devices/system.devices
    fi
}
MODEOF
chmod 0755 "$F"
dracut -f "/boot/initramfs-$(uname -r).img" "$(uname -r)"
lsinitrd "/boot/initramfs-$(uname -r).img" | grep -E 'system\.devices|qubes-ignore'
sync
(sleep 1; systemctl poweroff) >/dev/null 2>&1 &
DOM0
for _ in $(seq 1 60); do kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null || break; sleep 1; done
stop_vm

WORK=$W S3=off SECBOOT=0 TESTDISK=1 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "L01_AFTER_RC=$?"
cp "$VM/com1.log" "$L/08-l01-after-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|U42-L01-|Switching root|Switch Root|qubes_dom0|Volume group|not found|cryptsetup' | tail -30
python3 "$W/bin/u42-d0.py" "$VM" 180 - <<'DOM0'
set -eu
echo "=== L-01 AFTER DOM0 CHECK ==="
hostname; uname -r; findmnt /; lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS
pvs -o pv_name,vg_name,pv_uuid
echo "=== Reverting 90qubes-udev for ARM 3 ==="
cp -a /root/module-setup.sh.stock /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
dracut -f "/boot/initramfs-$(uname -r).img" "$(uname -r)"
lsinitrd "/boot/initramfs-$(uname -r).img" | grep -E 'system\.devices' || echo "NO_SYSTEM_DEVICES_REVERTED"
sync
(sleep 1; systemctl poweroff) >/dev/null 2>&1 &
DOM0
for _ in $(seq 1 60); do kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null || break; sleep 1; done
stop_vm

echo "=== 09: L-01 ARM 3 (REVERTED: stock initramfs restored + TESTDISK=1) ==="
WORK=$W S3=off SECBOOT=0 TESTDISK=1 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "L01_REVERT_RC=$?"
sleep 4
cp "$VM/com1.log" "$L/09-l01-reverted-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|U42-L01-|Switching root|Switch Root|qubes_dom0' | tail -25
stop_vm
echo "WAVE4A_DONE"
