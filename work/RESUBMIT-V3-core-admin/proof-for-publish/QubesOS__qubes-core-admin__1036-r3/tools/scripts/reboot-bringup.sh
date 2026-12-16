#!/bin/bash
# RESUBMIT-V3-core-admin: reboot the lab's dom0 (fresh state before each S3 run) and start the three test qubes
set -u
LAB=lab-rv3ca; D0=/srv/e2e/$LAB/d0; W=/srv/e2e/runs/RESUBMIT-V3-core-admin
HV() { timeout 150 python3 /srv/e2e/scripts/dom0-exec.py /srv/e2e/$LAB/vm/hvc1.sock "$1" 140; }
echo "== $(date -u +%FT%TZ) L0: reboot dom0; boot_id before: $(HV 'cat /proc/sys/kernel/random/boot_id' | tr -d '\r\n')"
HV 'for q in e2e-rv3ca-c1 e2e-rv3ca-fw e2e-rv3ca-up; do timeout 40 qvm-kill $q > /dev/null 2>&1; done; sync; echo qubes-stopped'
python3 /srv/e2e/scripts/dom0-exec.py /srv/e2e/$LAB/vm/hvc1.sock '(sleep 2; systemctl reboot) > /dev/null 2>&1 < /dev/null & echo reboot-requested' 20
sleep 5
timeout 1000 /srv/e2e/runs/RESUBMIT-V3-core-admin/scripts/unlock-lab.sh $LAB
python3 $W/scripts/hvc1-wait.py $LAB 900
HV 'systemctl start sshd; systemctl is-active sshd'
for i in $(seq 1 40); do timeout 20 $D0 true < /dev/null && break; sleep 5; done
echo "$(date -u +%FT%TZ) dom0 back, boot_id $(timeout 30 $D0 'cat /proc/sys/kernel/random/boot_id' < /dev/null)"
timeout 900 $D0 'for q in e2e-rv3ca-up e2e-rv3ca-fw e2e-rv3ca-c1; do s=$(date +%s); timeout 280 qvm-start $q > /dev/null 2>&1; echo "start $q rc=$? $(( $(date +%s)-s ))s"; done; qvm-ls --raw-data --fields NAME,STATE | grep -v Halted | tr "\n" " "; echo; rpm -q qubes-core-dom0' < /dev/null
echo "$(date -u +%FT%TZ) bring-up done"
