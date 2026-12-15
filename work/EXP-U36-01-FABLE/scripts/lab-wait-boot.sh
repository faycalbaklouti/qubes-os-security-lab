#!/bin/bash
S="ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none -o ConnectTimeout=20"
mkdir -p /srv/lanes/EXP-U36-01-FABLE/lab
while :; do
  out=$($S aws3 'bash /srv/e2e/u36f/lab-boot-aws3.sh < /dev/null' 2>&1); rc=$?
  echo "$(date -u +%FT%TZ) aws3 rc=$rc $(echo "$out" | grep -E 'CAPACITY|QEMU_PID|already running' | tr '\n' ' ')" >> /srv/lanes/EXP-U36-01-FABLE/lab/capacity.log
  if [ $rc -eq 0 ]; then echo "LAB_BOOT_STARTED $(echo "$out" | grep -E 'CAPACITY|QEMU_PID' | tr '\n' ' ')"; break; fi
  if [ $rc -ne 3 ] && [ $rc -ne 255 ]; then echo "LAB_BOOT_FAILED rc=$rc $(echo "$out" | tail -5 | tr '\n' ' ')"; exit 1; fi
  sleep 120
done
for i in $(seq 1 300); do
  line=$($S aws3 'tail -1 /srv/e2e/u36f/unlock.log' 2>/dev/null)
  case "$line" in DOM0_READY*) echo "$line"; exit 0;; DOM0_BOOT_TIMEOUT*) echo "$line"; exit 2;; esac
  sleep 10
done
echo "DOM0_WAIT_GAVE_UP"; exit 2
