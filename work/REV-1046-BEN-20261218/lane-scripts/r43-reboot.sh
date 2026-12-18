#!/bin/bash
# Reboot the R4.3 lab dom0 into the updated Xen and kernel, type the LUKS passphrase again, and print what runs after.
set -u
E=/srv/e2e/REV-1046-BEN-20261218
C="ssh -F $E/r43/vm/mux/ssh_config dom0"
offset=$(stat -c %s "$E/r43/vm/com1-boot.log")
$C 'qvm-shutdown --all --wait; echo "running before reboot: $(qvm-ls --running --raw-list | tr "\n" " ")"; systemctl reboot' || true
ssh -F $E/r43/vm/mux/ssh_config -O exit dom0 2>/dev/null
sleep 20
VMDIR=$E/r43/vm BOOT_TIMEOUT=1200 LOG_OFFSET=$offset python3 $E/scripts/unlock-wait.py
for i in $(seq 60); do timeout 20 $C true 2>/dev/null && break; sleep 10; done
$C 'echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) kernel $(uname -r) xen $(xl info xen_version) ksm_run $(cat /sys/kernel/mm/ksm/run) nproc $(nproc)"
for i in $(seq 60); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 5; done
echo "qubes $(qvm-ls --raw-list | wc -l), libvirt domains $(virsh -c xen:/// list --all --name | grep -c .), running: $(qvm-ls --running --raw-list | tr "\n" " ")"
rpm -q qubes-core-dom0; rpm -V qubes-core-dom0 | tr "\n" " "; echo'
echo R43_REBOOT_DONE
