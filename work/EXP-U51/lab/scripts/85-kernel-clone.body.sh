set -u
C=e2e-exp-u51-kerntpl
W=$(mktemp -d /tmp/e2e-exp-u51-XXXX)
echo "=== EXP-U51 85-kernel-clone $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) (shared nested lab, KSM on at L0)"
echo "### dom0: kernels dom0 offers to qubes; pvgrub packages"
rpm -q grub2-xen-pvh grub2-xen; ls /var/lib/qubes/vm-kernels/
echo "### page: 'clone either template to a new one, then: qvm-prefs <clone> virt_mode hvm; qvm-prefs <clone> kernel '''"
qvm-clone fedora-44-xfce $C 2>&1 | tail -1
qvm-prefs $C virt_mode hvm; qvm-prefs $C kernel ''; qvm-prefs $C maxmem 0; qvm-prefs $C memory 2000; qvm-prefs $C qrexec_timeout 300
qvm-prefs $C kernelopts "u51marker=1"
echo "dom0 prefs: kernel='$(qvm-prefs $C kernel)' kernelopts='$(qvm-prefs $C kernelopts)' virt_mode=$(qvm-prefs $C virt_mode) vcpus=$(qvm-prefs $C vcpus) memory=$(qvm-prefs $C memory)"
T0=$(date +%s); timeout 600 qvm-start $C > $W/ks.out 2>&1; rc=$?; echo "start rc=$rc after $(( $(date +%s) - T0 ))s"; tail -2 $W/ks.out
if [ $rc = 0 ] && [ "$(qvm-ls --raw-data -O state $C)" = Running ]; then
  echo "### inside the qube: which kernel booted, with which command line, and what dom0 still sets"
  timeout 300 qvm-run -p --no-gui -u root $C 'uname -r; cat /proc/cmdline; rpm -q kernel-core grub2-pc grub2-tools qubes-kernel-vm-support; ls /boot | head -12; nproc; grep MemTotal /proc/meminfo' 2>&1
else
  echo "### the clone did not come up as the page leaves it; console tails"
  tail -n 8 /var/log/xen/console/guest-$C-dm.log 2>/dev/null | cut -c1-180; tail -n 8 /var/log/xen/console/guest-$C.log 2>/dev/null | cut -c1-180
fi
qvm-kill $C >/dev/null 2>&1; sleep 5; qvm-remove -f $C 2>&1 | tail -1; rm -rf $W
echo "=== END 85-kernel-clone $(date -u +%FT%TZ)"
