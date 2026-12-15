#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26
VM=/srv/e2e/u26/vm
LS=$W/labssh.sh
OUT=$W/lab/18-reboot-noxenoprof.log
exec > $OUT 2>&1
echo "start $(date -u +%FT%TZ)"
cp $W/build/qubes-rel-noxenoprof/xen.gz $W/xen-4.19.6-noxenoprof.gz
sha256sum $W/xen-4.19.6-noxenoprof.gz
tar -C $W -cf - xen-4.19.6-noxenoprof.gz | $LS 'tar -C /boot -xf - && sha256sum /boot/xen-4.19.6*.gz && cp /boot/grub2/grub.cfg /boot/grub2/grub.cfg.u26bak && sed -i "s#/xen-4.19.6.gz#/xen-4.19.6-noxenoprof.gz#" /boot/grub2/grub.cfg && grep -n "xen-4.19.6" /boot/grub2/grub.cfg | head -4'
$LS 'qvm-shutdown --all --wait --timeout 300; echo "qvm-shutdown rc=$?"; xl list; sync'
$LS 'nohup bash -c "sleep 2; systemctl reboot" >/dev/null 2>&1 &' ; echo "reboot requested $(date -u +%FT%TZ)"
sleep 25
/srv/e2e/scripts/unlock-lab.sh u26; echo "unlock rc=$? $(date -u +%FT%TZ)"
for i in $(seq 1 40); do
  python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "systemctl start sshd; echo sshd-started" 60 2>&1 | grep -q sshd-started && break
  sleep 10
done
echo "sshd step done $(date -u +%FT%TZ)"
for i in $(seq 1 30); do $LS true 2>/dev/null && break; sleep 10; done
$LS 'echo "lab dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)"; xl info | grep -E "xen_version|xen_extra|cc_compiler|cc_compile_by|cc_compile_date"; xl dmesg | grep -i -E "xenoprof|Xen version" | head -3'
echo "end $(date -u +%FT%TZ)"
