#!/bin/bash
set -euo pipefail
B=/srv/e2e/u32v
VM=$B/vm
LOG=$B/logs/part2-fixes.log
exec > >(tee "$LOG") 2>&1

d0() { timeout "${2:-180}" "$B/bin/d0.sh" "$1"; }
qmp() { "$B/bin/qmpv.py" "$1"; }

recover_dom0() {
  qmp '{"execute":"blockdev-remove-medium","arguments":{"id":"sdcard0"}}' >/dev/null 2>&1 || true
  sleep 2
  local logstart=1
  if ! kill -0 "$(cat "$VM/qemu.pid" 2>/dev/null)" 2>/dev/null; then
    echo "RECOVER_COLD_BOOT $(date -u +%FT%TZ)"
    NO_WAIT=1 LAB_SMP=4 LAB_MEM=8192 "$B/bin/boot-u32v.sh"
  else
    echo "RECOVER_SYSTEM_RESET $(date -u +%FT%TZ)"
    logstart=$(( $(wc -c < "$VM/com1-boot.log") + 1 ))
    qmp '{"execute":"system_reset"}'
  fi
  local sends=0 last_send=0 seen_crypt=0
  for i in $(seq 1 240); do
    local now=$(date +%s)
    local new=$(tail -c +"$logstart" "$VM/com1-boot.log" 2>/dev/null || true)
    if grep -a -q "Linux version" <<<"$new"; then
      local after_lin="${new#*Linux version}"
      if [ "$seen_crypt" -eq 0 ] && grep -a -q -E "systemd-cryptsetup|Cryptography Setup|passphrase" <<<"$after_lin"; then
        seen_crypt=$now
      fi
      if [ "$seen_crypt" -gt 0 ] && ! grep -a -q "Switch Root" <<<"$after_lin"; then
        if [ $(( now - seen_crypt )) -ge 15 ] && [ $(( now - last_send )) -ge 45 ] && [ "$sends" -lt 8 ]; then
          sends=$((sends + 1)); last_send=$now
          echo "RECOVER_TYPE_PASS try=$sends"
          /srv/e2e/scripts/qmp.py u32v type "qubeslab\n"
        fi
      fi
      if grep -a -q "Switch Root" <<<"$after_lin" || [ "$sends" -gt 0 ]; then
        if timeout 15 "$B/bin/d0.sh" "echo DOM0_RECOVERED" 2>/dev/null | grep -q "DOM0_RECOVERED"; then
          echo "RECOVER_OK i=$i $(date -u +%FT%TZ)"
          return 0
        fi
      fi
    fi
    sleep 5
  done
  echo "RECOVER_TIMEOUT"
  return 1
}

echo "=== STEP 3A: RECOVER NORMAL DOM0 AFTER STOCK CARD-INIT BOOT ==="
recover_dom0

echo "=== STEP 3B: INSTALL REV-255-UKI (COMMIT 1 HOSTONLY + COMMIT 2 CMDLINE HOOK) ==="
MS_B64=$(base64 -w0 "$B/bin/module-setup.sh")
QL_B64=$(base64 -w0 "$B/bin/qubes-lvm-devices.sh")
d0 "
cp -a /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh /root/90qubes-udev-module-setup.sh.stock
echo '$MS_B64' | base64 -d > /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
echo '$QL_B64' | base64 -d > /usr/lib/dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh
chmod 0755 /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh /usr/lib/dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh
bash -n /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
sh -n /usr/lib/dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh
sha256sum /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh /usr/lib/dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh
dracut --print-cmdline | grep -o 'rd\.qubes\.lvm_device=[^ ]*' | tee /root/rd-qubes-lvm-opt.txt
" 120

echo "=== STEP 3C: LOAD mmc_block VIA BENIGN CARD, EJECT, REBUILD HOSTONLY (#255) ==="
qmp "{\"execute\":\"blockdev-change-medium\",\"arguments\":{\"id\":\"sdcard0\",\"filename\":\"$B/cards/ver-benign.img\",\"format\":\"raw\"}}"
d0 'for i in $(seq 1 45); do [ -b /dev/mmcblk0 ] && break; sleep 1; done; lsmod | grep mmc_block' 90
qmp '{"execute":"blockdev-remove-medium","arguments":{"id":"sdcard0"}}'
d0 '
for i in $(seq 1 30); do [ ! -e /dev/mmcblk0 ] && break; sleep 1; done
ls /dev/mmcblk0* 2>&1 || echo "SLOT_IS_EMPTY"
K=$(uname -r)
t0=$(date +%s)
kernel-install -v add "$K" "/boot/vmlinuz-$K" > /root/u32v-ki-p255.log 2>&1
echo "ki_p255_rc=$? elapsed=$(( $(date +%s) - t0 ))s"
lsinitrd "/boot/initramfs-$K.img" | grep -E "mmc_block|system\.devices|qubes-lvm-devices"
' 1200

echo "=== STEP 3D: BOOT ARM 2A (HOSTONLY #255 WITH ver-c09.img IN SD SLOT) ==="
"$B/bin/boot-arm.sh" p255-hostonly ver-c09.img

echo "=== STEP 3E: BUILD --no-hostonly INITRAMFS (UKI-STYLE) ==="
qmp '{"execute":"blockdev-remove-medium","arguments":{"id":"sdcard0"}}' >/dev/null 2>&1 || true
d0 '
K=$(uname -r)
cp -a /boot/grub2/grub.cfg /root/grub.cfg.stock
t0=$(date +%s)
dracut --no-hostonly -f "/boot/initramfs-$K.img" "$K" > /root/u32v-dracut-nohostonly.log 2>&1
echo "dracut_nohostonly_rc=$? elapsed=$(( $(date +%s) - t0 ))s"
lsinitrd "/boot/initramfs-$K.img" | grep -E "mmc_block|system\.devices|qubes-lvm-devices" || true
' 1200

echo "=== STEP 3F: BOOT ARM 2B (--no-hostonly WITHOUT rd.qubes.lvm_device=, EXPECT CARD ROOT) ==="
"$B/bin/boot-arm.sh" nohostonly-no-opt ver-c09.img

echo "=== STEP 3G: RECOVER DOM0, ADD rd.qubes.lvm_device= TO GRUB, BOOT ARM 2C (EXPECT DOM0 ROOT) ==="
recover_dom0
d0 '
OPT=$(cat /root/rd-qubes-lvm-opt.txt)
echo "Adding option: $OPT"
python3 - <<PY
opt = open("/root/rd-qubes-lvm-opt.txt").read().strip()
p = "/boot/grub2/grub.cfg"
s = open(p).read()
assert "rd.qubes.hide_all_usb" in s
s2 = s.replace("rd.qubes.hide_all_usb", "rd.qubes.hide_all_usb " + opt)
open(p, "w").write(s2)
PY
grep -m2 "rd.qubes.lvm_device=" /boot/grub2/grub.cfg
' 60

"$B/bin/boot-arm.sh" nohostonly-with-opt ver-c09.img

echo "=== PART2_ALL_DONE ==="
