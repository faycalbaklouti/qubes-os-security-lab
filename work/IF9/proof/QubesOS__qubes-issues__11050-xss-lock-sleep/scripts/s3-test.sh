#!/bin/bash
# Nested S3 trial for lane IF9: suspend the Qubes OS 4.3.2 lab dom0 (Xen under QEMU/KVM, KSM on at L0)
# with systemctl suspend, wait for QEMU to report "suspended", then wake it with QMP system_wakeup.
set -u
OUT=/srv/qubes-lab/runs/IF9/s3; mkdir -p $OUT
exec > >(tee $OUT/s3.log) 2>&1
QMP="/srv/e2e/scripts/qmp.py if9"
d0() { printf '%s\n' "$*" | timeout ${T:-120} /srv/e2e/if9/d0 'bash -s'; }
ts() { date -u +%FT%TZ; }
shot() { $QMP screendump $OUT/$1.ppm >/dev/null && python3 -c "from PIL import Image; Image.open('$OUT/$1.ppm').save('$OUT/$1.png')" && rm -f $OUT/$1.ppm && echo "$(ts) full-screen capture: $1.png"; }
COM=/srv/e2e/if9/vm/com1-boot.log; COM0=$(wc -c < $COM)
echo "== $(ts) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0)"
d0 'echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"; echo "power/state: $(cat /sys/power/state)  mem_sleep: $(cat /sys/power/mem_sleep)"; xl info | grep -E "^xen_(version|extra|commandline)"; rpm -q qubes-core-dom0-linux qubes-core-dom0 kernel-latest 2>/dev/null; qvm-ls --running --raw-data --fields NAME,STATE,VIRT_MODE; echo "-- inhibitors"; systemd-inhibit --list --no-pager; echo "-- sleep hooks"; ls -la /usr/lib/systemd/system-sleep/ /etc/systemd/system/sleep.target.wants/ 2>/dev/null'
$QMP cmd '{"execute":"query-status"}'
shot s3-0-before
d0 'date -u +%FT%TZ; journalctl --cursor-file=/root/if9/s3.cursor -n 0 --no-pager >/dev/null 2>&1; (sleep 3; systemctl suspend) >/dev/null 2>&1 & echo "suspend requested"'
st=""
for i in $(seq 1 60); do st=$($QMP cmd '{"execute":"query-status"}'); echo "$(ts) $st"; echo "$st" | grep -q '"suspended"' && break; sleep 3; done
shot s3-1-during
echo "-- L1 serial console since the request:"; tail -c +$((COM0+1)) $COM | tr -d '\r' | tail -40
if echo "$st" | grep -q '"suspended"'; then
  sleep 15
  echo "$(ts) sending QMP system_wakeup"; $QMP cmd '{"execute":"system_wakeup"}'
  for i in $(seq 1 40); do st=$($QMP cmd '{"execute":"query-status"}'); echo "$(ts) $st"; echo "$st" | grep -q '"running"' && break; sleep 3; done
fi
sleep 30
shot s3-2-after
echo "-- L1 serial console after wake:"; tail -c +$((COM0+1)) $COM | tr -d '\r' | tail -60
T=180 d0 'date -u +%FT%TZ; echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"; journalctl --cursor-file=/root/if9/s3.cursor --no-pager | grep -i -E "suspend|resum|sleep|PM:|ACPI|qubes|freez|Lid|lock" | tail -80; echo "-- xl dmesg"; xl dmesg | tail -40; echo "-- running"; qvm-ls --running --raw-data --fields NAME,STATE; xl list'
echo "S3_DONE $(ts)"
