#!/bin/bash
# EXP-U32 (runs on the lab host): kernel update with a card in the SD slot, then reboot dom0 with the card left in.
# Usage: boottest.sh <tag> <card.img>   Records the serial log of the new boot, screen dumps, and either the
# card's diagnostic init output (dom0 booted the card) or dom0's state after a normal boot.
set -u
TAG=${1:?tag}; CARD=${2:?card}
B=/srv/e2e/u32; VM=$B/vm; DB=/root/completion-20261212/EXP-U32/bin
OUT=$B/logs/boot-$TAG; mkdir -p "$OUT"
shot() {
  $B/bin/qmpc.py "{\"execute\":\"screendump\",\"arguments\":{\"filename\":\"$OUT/$1.ppm\"}}" >/dev/null 2>&1 &&
    ffmpeg -loglevel error -y -i "$OUT/$1.ppm" "$OUT/$1.png" && rm -f "$OUT/$1.ppm" && echo "screenshot $OUT/$1.png"
}
echo "BOOT_START $TAG $(date -u +%FT%TZ) host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) card=$CARD sha256=$(sha256sum < "$B/cards/$CARD" | cut -c1-16)"
$B/bin/qmpc.py '{"execute":"blockdev-remove-medium","arguments":{"id":"sdcard0"}}' >/dev/null 2>&1 || true
timeout 120 $B/bin/d0.sh 'for i in $(seq 1 30); do [ ! -e /dev/mmcblk0 ] && break; sleep 2; done; ls /dev/mmcblk0* 2>&1 || true'
$B/bin/qmpc.py "{\"execute\":\"blockdev-change-medium\",\"arguments\":{\"id\":\"sdcard0\",\"filename\":\"$B/cards/$CARD\",\"format\":\"raw\"}}"
timeout 180 $B/bin/d0.sh 'for i in $(seq 1 45); do [ -b /dev/mmcblk0 ] && break; sleep 2; done; udevadm settle -t 120; lsblk -o NAME,SIZE,TYPE,FSTYPE /dev/mmcblk0 2>&1; lsmod | grep mmc_block'
echo "BOOT_STEP kernel-update $(date -u +%FT%TZ)"
timeout 2400 $B/bin/d0.sh "$DB/u32-kernel-update.sh $TAG-kernel-update" > "$OUT/kernel-update.txt" 2>&1
ku_rc=$?
grep -E 'kernel-install exit|^(before|after): .*mmc_block|system.devices|SUBSYSTEMS=="mmc"|re=' "$OUT/kernel-update.txt"
if [ "$ku_rc" -ne 0 ] || ! grep -q "kernel-install exit=0" "$OUT/kernel-update.txt"; then
  echo "BOOT_ABORT $TAG kernel-update failed (rc=$ku_rc)"
  exit 1
fi
echo "BOOT_STEP reboot $(date -u +%FT%TZ) (card stays in the slot)"
logstart=$(( $(wc -c < "$VM/com1-boot.log") + 1 ))
( timeout 180 $B/bin/d0.sh "qvm-shutdown --all --wait --timeout 120 >/dev/null 2>&1; sync; echo dom0-before-reboot boot_id=\$(cat /proc/sys/kernel/random/boot_id); systemctl reboot" > "$OUT/reboot-cmd.txt" 2>&1 & )
reset_sent=0
unmounted_at=0
typed=0
for i in $(seq 1 240); do
  new=$(tail -c +$logstart "$VM/com1-boot.log")
  if [ "$reset_sent" -eq 0 ] && ! grep -a -q "Building a PV Dom0" <<<"$new"; then
    if [ "$unmounted_at" -eq 0 ] && grep -a -q "Unmounted /oldroot" <<<"$new"; then unmounted_at=$i; fi
    if [ "$unmounted_at" -gt 0 ] && [ $(( i - unmounted_at )) -ge 8 ]; then
      echo "BOOT_STEP nested-q35-reboot-hung-after-unmount sending QMP system_reset $(date -u +%FT%TZ)"
      $B/bin/qmpc.py '{"execute":"system_reset"}'
      reset_sent=1
    fi
  fi
  if grep -a -q "U32-INIT: done" <<<"$new"; then
    echo "BOOT_STEP U32-INIT-seen-early $(date -u +%FT%TZ)"
    break
  fi
  if [ "$typed" -eq 0 ] && grep -a -q "Linux version" <<<"$new" && grep -a -q -E "cryptsetup|Cryptography Setup" <<<"${new#*Linux version}"; then
    sleep 15; /srv/e2e/scripts/qmp.py u32 type "qubeslab\n"; echo "BOOT_STEP typed passphrase $(date -u +%FT%TZ) after $((i*5)) s"; typed=1; break
  fi
  sleep 5
done
for i in $(seq 1 6); do sleep 10; shot "after-unlock-$((i*10))s"; done
result=none
for i in $(seq 1 90); do
  seg=$(tail -c +$logstart "$VM/com1-boot.log")
  if grep -q "U32-INIT: done" <<<"$seg"; then result=card-init; break; fi
  if timeout 20 $B/bin/d0.sh "true" >/dev/null 2>&1; then result=dom0-normal; break; fi
  sleep 10
done
tail -c +$logstart "$VM/com1-boot.log" > "$OUT/com1-this-boot.log"
echo "BOOT_RESULT $TAG $result $(date -u +%FT%TZ)"
grep -a -E "U32-|Please enter passphrase|EXT4-fs \(dm-|Multiple VGs|qubes_dom0|lvm|mmcblk|sdhci|pciback" "$OUT/com1-this-boot.log" | grep -a -v -E 'audit' | head -60
if [ "$result" = card-init ]; then
  shot card-init-screen
else
  timeout 300 $B/bin/d0.sh "echo boot_id=\$(cat /proc/sys/kernel/random/boot_id); findmnt -n -o SOURCE,FSTYPE /; lsblk -o NAME,TYPE,FSTYPE,LABEL,MOUNTPOINTS | grep -v -E 'qubes_dom0-vm--'; lspci -nnk -s 00:05.0; ls -la /dev/mmcblk* 2>&1; dmsetup ls | grep -v -E 'vm--'; journalctl -b -o short-monotonic --no-pager | grep -a -E 'qubes-pciback|pciback|lvm|qubes_dom0|mmc|sdhci|Multiple VGs' | grep -v audit | head -40" > "$OUT/dom0-after-boot.txt" 2>&1
  cat "$OUT/dom0-after-boot.txt"
  shot dom0-normal-screen
fi
echo "BOOT_DONE $TAG $(date -u +%FT%TZ)"
