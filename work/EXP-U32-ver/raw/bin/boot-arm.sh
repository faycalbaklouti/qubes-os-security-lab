#!/bin/bash
set -euo pipefail
B=/srv/e2e/u32v
VM=$B/vm
TAG=${1:?tag}
CARD=${2:?card}
OUT=$B/logs/boot-$TAG
mkdir -p "$OUT"

shot() {
  "$B/bin/qmpv.py" "{\"execute\":\"screendump\",\"arguments\":{\"filename\":\"$OUT/$1.ppm\"}}" >/dev/null 2>&1 &&
    ffmpeg -loglevel error -y -i "$OUT/$1.ppm" "$OUT/$1.png" && rm -f "$OUT/$1.ppm" && echo "SHOT $OUT/$1.png"
}

echo "=== BOOT_ARM $TAG card=$CARD $(date -u +%FT%TZ) ==="
"$B/bin/qmpv.py" '{"execute":"blockdev-remove-medium","arguments":{"id":"sdcard0"}}' >/dev/null 2>&1 || true
sleep 2
"$B/bin/qmpv.py" "{\"execute\":\"blockdev-change-medium\",\"arguments\":{\"id\":\"sdcard0\",\"filename\":\"$B/cards/$CARD\",\"format\":\"raw\"}}"
sleep 3

logstart=$(( $(wc -c < "$VM/com1-boot.log") + 1 ))
if timeout 120 "$B/bin/d0.sh" "sync; echo BEFORE_REBOOT_BOOTID=\$(cat /proc/sys/kernel/random/boot_id); qvm-shutdown --all --wait --timeout 60 >/dev/null 2>&1 || true; systemctl reboot"; then
  echo "REBOOT_CMD_SENT"
else
  echo "REBOOT_CMD_FAILED_USING_SYSTEM_RESET"
  "$B/bin/qmpv.py" '{"execute":"system_reset"}'
fi

reset_sent=0
unmounted_at=0
sends=0
last_send=0
seen_crypt=0
result=timeout

for i in $(seq 1 240); do
  now=$(date +%s)
  new=$(tail -c +"$logstart" "$VM/com1-boot.log")
  if [ "$reset_sent" -eq 0 ] && ! grep -a -q "Building a PV Dom0" <<<"$new"; then
    if [ "$unmounted_at" -eq 0 ] && grep -a -q -E "Unmounted /oldroot|Rebooting\." <<<"$new"; then
      unmounted_at=$i
    fi
    if [ "$unmounted_at" -gt 0 ] && [ $(( i - unmounted_at )) -ge 6 ]; then
      echo "HUNG_REBOOT_SENDING_SYSTEM_RESET at i=$i"
      "$B/bin/qmpv.py" '{"execute":"system_reset"}'
      reset_sent=1
    fi
  fi
  if grep -a -q "U32VER-INIT: done" <<<"$new"; then
    result=card-init
    shot card-init-screen || true
    break
  fi
  if grep -a -q "Linux version" <<<"$new"; then
    after_lin="${new#*Linux version}"
    if [ "$seen_crypt" -eq 0 ] && grep -a -q -E "systemd-cryptsetup|Cryptography Setup|passphrase" <<<"$after_lin"; then
      seen_crypt=$now
      echo "SEEN_CRYPT at i=$i"
    fi
    if [ "$seen_crypt" -gt 0 ] && ! grep -a -q "Switch Root" <<<"$after_lin" && ! grep -a -q "U32VER-INIT" <<<"$after_lin"; then
      if [ $(( now - seen_crypt )) -ge 15 ] && [ $(( now - last_send )) -ge 45 ] && [ "$sends" -lt 8 ]; then
        sends=$((sends + 1))
        last_send=$now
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

tail -c +"$logstart" "$VM/com1-boot.log" > "$OUT/com1-this-boot.log"
echo "BOOT_ARM_RESULT $TAG $result $(date -u +%FT%TZ)"
grep -a -E "U32VER-|EXT4-fs \(dm-|Volume group|qubes_dom0|mmcblk|sdhci|LVM uses only" "$OUT/com1-this-boot.log" | grep -a -v audit | head -60
if [ "$result" = "dom0-normal" ]; then
  timeout 90 "$B/bin/d0.sh" '
    echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
    findmnt -rn -o SOURCE,FSTYPE /
    lsblk -o NAME,TYPE,FSTYPE,MOUNTPOINTS | grep -v "qubes_dom0-vm--"
    journalctl -b --no-pager | grep -E "dracut-initqueue|qubes_dom0|mmcblk|LVM uses only|excluded" | grep -v audit | head -40
  ' > "$OUT/dom0-after-boot.txt" 2>&1 || true
  cat "$OUT/dom0-after-boot.txt"
fi
echo "BOOT_ARM_DONE $TAG $result"
