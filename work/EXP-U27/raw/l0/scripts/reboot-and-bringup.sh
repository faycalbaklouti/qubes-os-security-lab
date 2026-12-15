#!/bin/bash
set -u
D0=/srv/e2e/u27/d0; LOG=/srv/qubes-lab/runs/EXP-U27/chain.log
exec >> $LOG 2>&1
echo "$(date -u +%FT%TZ) STEP reboot dom0 for a fresh S3 state (runs 2, 3, 3b and two hold checks woke at once); boot_id before $(timeout 20 $D0 'cat /proc/sys/kernel/random/boot_id' </dev/null)"
timeout 120 $D0 'for q in $(qvm-ls --raw-data --fields NAME,STATE | awk -F"|" "\$2!=\"Halted\" && \$1!=\"dom0\" {print \$1}"); do timeout 60 qvm-kill $q >/dev/null 2>&1; done; sync; (sleep 2; systemctl reboot) >/dev/null 2>&1 < /dev/null & echo reboot-requested' < /dev/null
sleep 5
timeout 1000 /srv/e2e/scripts/unlock-lab.sh u27
for i in $(seq 1 90); do python3 /srv/e2e/scripts/dom0-exec.py /srv/e2e/u27/vm/hvc1.sock "systemctl start sshd && systemctl is-active sshd" 30 2>/dev/null | grep -q active && break; sleep 10; done
for i in $(seq 1 30); do timeout 20 $D0 true </dev/null && break; sleep 10; done
echo "$(date -u +%FT%TZ) dom0 back, boot_id $(timeout 20 $D0 'cat /proc/sys/kernel/random/boot_id' </dev/null)"
timeout 1500 $D0 'for q in e2e-u27-up e2e-u27-fwa e2e-u27-fwb e2e-u27-vpn e2e-u27-c1 e2e-u27-vc; do s=$(date +%s); timeout 400 qvm-start $q >/dev/null 2>&1; echo "$q rc=$? $(( $(date +%s)-s ))s"; done; for q in sys-firewall sys-whonix sys-usb; do qvm-check --running $q >/dev/null 2>&1 && timeout 120 qvm-shutdown --wait $q; done; qvm-ls --raw-data --fields NAME,STATE | grep -v Halted | tr "\n" " "; echo; cat /sys/firmware/acpi/interrupts/ff_pwr_btn /sys/firmware/acpi/interrupts/ff_rt_clk; echo "$(date -u +%FT%TZ) LAB: dom0 rebooted for a fresh S3 state, boot_id $(cat /proc/sys/kernel/random/boot_id)" >> /root/completion-20261212/EXP-U27/runs/progress.log' < /dev/null
echo "$(date -u +%FT%TZ) STEP bring-up done"
