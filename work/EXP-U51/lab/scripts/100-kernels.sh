#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/100-kernels.log 2>&1
echo "=== EXP-U51 100-kernels $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
while [ ! -f /root/completion-20261212/EXP-U51/logs/12-custom-persist.done ]; do sleep 15; done; echo "(queued: started after 12-custom-persist finished, $(date -u +%T))"
set -u
C=e2e-exp-u51-kerntpl; A=e2e-exp-u51-kernapp
echo "### page: 'To install grub2-xen-pvh run the command sudo qubes-dom0-update pvgrub2-pvh'"
rpm -q grub2-xen-pvh grub2-xen; ls /var/lib/qubes/vm-kernels/; rpm -qf /var/lib/qubes/vm-kernels/pvgrub2-pvh 2>&1
qubes-dom0-update -y pvgrub2-pvh 2>&1 | tail -6; echo "rc=${PIPESTATUS[0]}"
echo "### default kernel options dom0 adds for its own kernels"; cat /var/lib/qubes/vm-kernels/*/default-kernelopts-common.txt 2>/dev/null | sort -u
echo "### page: 'Non-minimal debian and fedora templates already have grub and related tools preinstalled'"
qvm-run -p --no-gui -u root fedora-44-xfce 'rpm -q kernel kernel-core grub2-pc grub2-tools qubes-kernel-vm-support 2>&1; ls /boot | head' 2>&1; qvm-shutdown --wait fedora-44-xfce
echo "### page: clone the template, then qvm-prefs <clone> virt_mode hvm; qvm-prefs <clone> kernel ''"
qvm-clone fedora-44-xfce $C; qvm-prefs $C virt_mode hvm; qvm-prefs $C kernel ''; qvm-prefs $C maxmem 0; qvm-prefs $C memory 1500; qvm-prefs $C qrexec_timeout 600
qvm-prefs $C kernelopts "u51marker=1"
echo "--- start as the page leaves it (no in-qube kernel installed yet)"
timeout 900 qvm-start $C; echo "start rc=$?"; qvm-ls --raw-data -O name,state $C
tail -5 /var/log/xen/console/guest-$C-dm.log 2>/dev/null; tail -5 /var/log/xen/console/guest-$C.log 2>/dev/null
qvm-kill $C >/dev/null 2>&1
echo "### page 'Installing kernel in Fedora VM' needs the qube running: boot it with dom0's kernel to install, then switch back"
qvm-prefs -D $C kernel; qvm-prefs $C virt_mode pvh
qvm-start $C 2>&1 | tail -1
qvm-run -p --no-gui -u root $C 'dnf -q -y install kernel qubes-kernel-vm-support grub2 >/tmp/dnf.log 2>&1; echo "dnf rc=$?"; tail -3 /tmp/dnf.log; rpm -q kernel grub2-pc qubes-kernel-vm-support; grub2-install /dev/xvda 2>&1 | tail -2; grub2-mkconfig -o /boot/grub2/grub.cfg 2>&1 | tail -3' 2>&1
qvm-shutdown --wait $C
qvm-prefs $C virt_mode hvm; qvm-prefs $C kernel ''
timeout 900 qvm-start $C; echo "start with in-qube kernel rc=$?"
echo "### what dom0 still controls"
qvm-run -p --no-gui -u root $C 'uname -r; cat /proc/cmdline; nproc; grep MemTotal /proc/meminfo' 2>&1
echo "dom0 prefs: kernel='$(qvm-prefs $C kernel)' kernelopts='$(qvm-prefs $C kernelopts)' virt_mode=$(qvm-prefs $C virt_mode) vcpus=$(qvm-prefs $C vcpus) memory=$(qvm-prefs $C memory) netvm='$(qvm-prefs $C netvm)'"
qvm-shutdown --wait $C
qvm-prefs $C qrexec_timeout 300
for m in "pvh pvgrub2-pvh" "pv pvgrub2-pvh" "pv pvgrub2"; do set -- $m
  echo "### page note: virt_mode $1 with kernel $2"
  if [ -e /var/lib/qubes/vm-kernels/$2 ]; then qvm-prefs $C virt_mode $1; qvm-prefs $C kernel $2; timeout 600 qvm-start $C > /root/qs.out 2>&1; echo "start rc=$?"; tail -2 /root/qs.out; qvm-run -p --no-gui $C 'uname -r' 2>&1 | head -2; qvm-kill $C >/dev/null 2>&1; sleep 3; else echo "no /var/lib/qubes/vm-kernels/$2 in dom0"; fi
done
rm -f /root/qs.out; qvm-prefs $C virt_mode hvm; qvm-prefs $C kernel ''
echo "### an app qube based on the clone"
qvm-create -t $C -l red $A; qvm-prefs $A kernel; qvm-prefs $A virt_mode; qvm-prefs $A kernelopts
qvm-remove -f $A; qvm-remove -f $C

echo "=== END 100-kernels $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/100-kernels.done
