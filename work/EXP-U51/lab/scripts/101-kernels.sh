#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/101-kernels.log 2>&1
echo "=== EXP-U51 101-kernels $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
set -u
C=e2e-exp-u51-kerntpl
echo "### dom0 before: grub packages and the kernels dom0 offers to qubes"
rpm -q grub2-xen-pvh grub2-xen; ls /var/lib/qubes/vm-kernels/
echo "### page: 'To install grub2-xen-pvh run the command sudo qubes-dom0-update pvgrub2-pvh'"
for i in 1 2 3; do qubes-dom0-update -y pvgrub2-pvh > /root/test-d0u.out 2>&1; rc=$?; grep -v -E '^\s*$' /root/test-d0u.out | tail -6; echo "rc=$rc"; grep -q -i -E "failed to download|cannot download|curl error|Status code" /root/test-d0u.out && { echo "(download problem, retry in 60 s)"; sleep 60; } || break; done
rpm -q grub2-xen-pvh; ls /var/lib/qubes/vm-kernels/; rpm -qf /var/lib/qubes/vm-kernels/pvgrub2-pvh 2>&1; rm -f /root/test-d0u.out
echo "### page: clone a non-minimal template, then qvm-prefs <clone> virt_mode hvm; qvm-prefs <clone> kernel ''"
for i in $(seq 1 90); do [ "$(qvm-ls --raw-data -O state fedora-44-xfce)" = Halted ] && break; sleep 20; done; echo "(template state before clone: $(qvm-ls --raw-data -O state fedora-44-xfce))"
qvm-clone fedora-44-xfce $C 2>&1 | tail -1
qvm-prefs $C virt_mode hvm; qvm-prefs $C kernel ''; qvm-prefs $C maxmem 0; qvm-prefs $C memory 1500; qvm-prefs $C qrexec_timeout 600
qvm-prefs $C kernelopts "u51marker=1"
echo "dom0 prefs: kernel='$(qvm-prefs $C kernel)' kernelopts='$(qvm-prefs $C kernelopts)' virt_mode=$(qvm-prefs $C virt_mode) vcpus=$(qvm-prefs $C vcpus) memory=$(qvm-prefs $C memory)"
timeout 900 qvm-start $C > /root/test-ks.out 2>&1; rc=$?; echo "start rc=$rc"; tail -2 /root/test-ks.out
if [ "$(qvm-ls --raw-data -O state $C)" = Running ] && [ $rc = 0 ]; then
  echo "### inside the qube (its own kernel?) and what dom0 still sets"
  timeout 600 qvm-run -p --no-gui -u root $C 'uname -r; cat /proc/cmdline; rpm -q kernel-core grub2-pc grub2-tools qubes-kernel-vm-support; ls /boot | head -12; nproc; grep MemTotal /proc/meminfo' 2>&1
  HASKERNEL=1
else
  echo "### the clone did not come up as the page leaves it; console tails"
  tail -n 8 /var/log/xen/console/guest-$C-dm.log 2>/dev/null | cut -c1-180; tail -n 8 /var/log/xen/console/guest-$C.log 2>/dev/null | cut -c1-180
  HASKERNEL=0
fi
qvm-kill $C >/dev/null 2>&1; sleep 5
if [ $HASKERNEL = 1 ] && [ -e /var/lib/qubes/vm-kernels/pvgrub2-pvh ]; then
  echo "### page note: virt_mode pvh with kernel pvgrub2-pvh (boots the qube's own kernel through dom0's pvgrub)"
  qvm-prefs $C virt_mode pvh; qvm-prefs $C kernel pvgrub2-pvh
  timeout 900 qvm-start $C > /root/test-ks.out 2>&1; echo "start rc=$?"; tail -2 /root/test-ks.out
  timeout 600 qvm-run -p --no-gui $C 'uname -r; cat /proc/cmdline' 2>&1 | head -3
  qvm-kill $C >/dev/null 2>&1; sleep 5
fi
rm -f /root/test-ks.out; qvm-remove -f $C 2>&1 | tail -1

echo "=== END 101-kernels $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/101-kernels.done
