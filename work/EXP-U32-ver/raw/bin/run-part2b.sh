#!/bin/bash
set -euo pipefail
B=/srv/e2e/u32v
VM=$B/vm
LOG=$B/logs/part2b-nohostonly-arms.log
exec > >(tee "$LOG") 2>&1

d0() { timeout "${2:-180}" "$B/bin/d0.sh" "$1"; }
qmp() { "$B/bin/qmpv.py" "$1"; }

boot_nohostonly_arm() {
  local tag="$1"
  local mode="$2"
  local out="$B/logs/boot-$tag"
  mkdir -p "$out"
  echo "=== BOOT_NOHOSTONLY $tag mode=$mode $(date -u +%FT%TZ) ==="
  qmp '{"execute":"blockdev-remove-medium","arguments":{"id":"sdcard0"}}' >/dev/null 2>&1 || true
  sleep 2
  qmp "{\"execute\":\"blockdev-change-medium\",\"arguments\":{\"id\":\"sdcard0\",\"filename\":\"$B/cards/ver-c09.img\",\"format\":\"raw\"}}"
  sleep 2
  local logstart=$(( $(wc -c < "$VM/com1-boot.log") + 1 ))
  if [ "$mode" = "reset" ]; then
    qmp '{"execute":"system_reset"}'
  else
    d0 "sync; qvm-shutdown --all --wait --timeout 60 >/dev/null 2>&1 || true; systemctl reboot" 120 || qmp '{"execute":"system_reset"}'
  fi
  local reset_sent=0 unmounted_at=0 seen_mmc=0 sends=0 last_send=0 result=timeout
  for i in $(seq 1 200); do
    local now=$(date +%s)
    local new=$(tail -c +"$logstart" "$VM/com1-boot.log")
    if [ "$mode" = "reboot" ] && [ "$reset_sent" -eq 0 ] && ! grep -a -q "Building a PV Dom0" <<<"$new"; then
      if [ "$unmounted_at" -eq 0 ] && grep -a -q -E "Unmounted /oldroot|Rebooting\." <<<"$new"; then unmounted_at=$i; fi
      if [ "$unmounted_at" -gt 0 ] && [ $(( i - unmounted_at )) -ge 6 ]; then
        qmp '{"execute":"system_reset"}'; reset_sent=1
      fi
    fi
    if grep -a -q "U32VER-INIT: done" <<<"$new"; then
      result=card-init
      qmp "{\"execute\":\"screendump\",\"arguments\":{\"filename\":\"$out/card-init-screen.ppm\"}}" >/dev/null 2>&1 &&
        ffmpeg -loglevel error -y -i "$out/card-init-screen.ppm" "$out/card-init-screen.png" && rm -f "$out/card-init-screen.ppm"
      break
    fi
    if grep -a -q "Linux version" <<<"$new"; then
      local after_lin="${new#*Linux version}"
      if [ "$seen_mmc" -eq 0 ] && grep -a -q "mmcblk0:" <<<"$after_lin"; then
        seen_mmc=$now
        echo "SEEN_MMC at i=$i (waiting 30s before passphrase so lvm_scan settles on mmcblk0 first)"
      fi
      if [ "$seen_mmc" -gt 0 ] && ! grep -a -q "Switch Root" <<<"$after_lin" && ! grep -a -q "U32VER-INIT" <<<"$after_lin"; then
        if [ $(( now - seen_mmc )) -ge 30 ] && [ $(( now - last_send )) -ge 40 ] && [ "$sends" -lt 6 ]; then
          sends=$((sends + 1)); last_send=$now
          echo "TYPING_PASSPHRASE try=$sends at i=$i"
          /srv/e2e/scripts/qmp.py u32v type "qubeslab\n"
        fi
      fi
      if grep -a -q "Switch Root" <<<"$after_lin" || [ "$sends" -gt 0 ]; then
        if timeout 15 "$B/bin/d0.sh" "echo DOM0_BOOTED_OK" 2>/dev/null | grep -q "DOM0_BOOTED_OK"; then
          result=dom0-normal
          break
        fi
      fi
    fi
    sleep 5
  done
  tail -c +"$logstart" "$VM/com1-boot.log" > "$out/com1-this-boot.log"
  echo "BOOT_NOHOSTONLY_RESULT $tag $result $(date -u +%FT%TZ)"
  grep -a -E "U32VER-|EXT4-fs \(dm-|Volume group|qubes_dom0|mmcblk|LVM uses only" "$out/com1-this-boot.log" | grep -a -v audit | head -40
  if [ "$result" = "dom0-normal" ]; then
    d0 '
      echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
      cat /proc/cmdline
      findmnt -rn -o SOURCE,FSTYPE /
      journalctl -b --no-pager | grep -E "LVM uses only|dracut-initqueue|qubes_dom0|mmcblk|excluded" | grep -v audit | head -40
    ' 90 > "$out/dom0-after-boot.txt" 2>&1 || true
    cat "$out/dom0-after-boot.txt"
  fi
}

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
  for i in $(seq 1 200); do
    local now=$(date +%s)
    local new=$(tail -c +"$logstart" "$VM/com1-boot.log" 2>/dev/null || true)
    if grep -a -q "Linux version" <<<"$new"; then
      local after_lin="${new#*Linux version}"
      if [ "$seen_crypt" -eq 0 ] && grep -a -q -E "systemd-cryptsetup|Cryptography Setup|passphrase" <<<"$after_lin"; then seen_crypt=$now; fi
      if [ "$seen_crypt" -gt 0 ] && ! grep -a -q "Switch Root" <<<"$after_lin"; then
        if [ $(( now - seen_crypt )) -ge 15 ] && [ $(( now - last_send )) -ge 45 ] && [ "$sends" -lt 8 ]; then
          sends=$((sends + 1)); last_send=$now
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

boot_nohostonly_arm nohostonly-no-opt-v2 reset

echo "=== STEP 3G: RECOVER DOM0 & ADD rd.qubes.lvm_device= TO GRUB ==="
recover_dom0
d0 '
python3 - <<PY
opt = open("/root/rd-qubes-lvm-opt.txt").read().strip()
p = "/boot/grub2/grub.cfg"
s = open(p).read()
assert "rd.qubes.hide_all_usb" in s
if opt not in s:
    s = s.replace("rd.qubes.hide_all_usb", "rd.qubes.hide_all_usb " + opt)
    open(p, "w").write(s)
PY
grep -m2 "rd.qubes.lvm_device=" /boot/grub2/grub.cfg
' 60

boot_nohostonly_arm nohostonly-with-opt reboot

echo "=== PART2B_ALL_DONE ==="
