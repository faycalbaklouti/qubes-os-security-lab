#!/bin/bash
# REV-1047-BEN, R4.4 lab: dom0's virt_mode as qubesd reports it with one qubes-core-dom0 package (run as root in dom0).
# usage: vmcheck44.sh <label> [rpm]   (no rpm: the installed package); the stock package is restored afterwards.
set -u
D=/root/r47
LABEL=$1
RPM=${2:-}
STOCK=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm
mkdir -p $D/logs
LOG=$D/logs/vmcheck-$LABEL.log
exec > >(tee -a "$LOG") 2>&1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
wait_qubesd() { for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
echo "$(date -u +%FT%TZ) VMCHECK $LABEL start (installed $(rpm -q qubes-core-dom0); to test: ${RPM:-none}; boot_id $BOOT)" | tee -a $D/SWAP.log
if [ -n "$RPM" ]; then
    rpm -Uvh --oldpackage --replacepkgs "$RPM" > /dev/null || { echo "install $RPM failed"; exit 1; }
    echo "$(date -u +%FT%TZ) SWAP installed $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> $D/SWAP.log
    systemctl restart qubesd; wait_qubesd
fi
echo "== installed: $(rpm -q qubes-core-dom0)"
echo "== kernel: $(cat /sys/hypervisor/guest_type 2>&1); xen: $(xl info | sed -n 's/^xen_version *: //p'); xl type: $(xl list -l 0 | grep -m1 '"type"' | tr -d ' ,')"
echo '$ qvm-prefs dom0 virt_mode'
qvm-prefs dom0 virt_mode; echo "rc=$?"
echo '$ qubesd-query --empty dom0 admin.vm.property.Get dom0 virt_mode'
qubesd-query --empty dom0 admin.vm.property.Get dom0 virt_mode | tr '\0' ' '; echo
echo '$ qubesd-query --empty dom0 admin.vm.property.GetAll dom0 (virt_mode line, number of properties)'
qubesd-query --empty dom0 admin.vm.property.GetAll dom0 > /tmp/getall.bin
tr '\0' '\n' < /tmp/getall.bin | grep '^virt_mode ' || echo "(no virt_mode line)"
echo "properties listed: $(tr '\0' '\n' < /tmp/getall.bin | grep -c ' default=')"
echo '$ qvm-ls --raw-data -O name,virt_mode dom0 sys-net sys-usb'
qvm-ls --raw-data -O name,virt_mode dom0 sys-net sys-usb
echo '$ qvm-prefs dom0 virt_mode pvh'
qvm-prefs dom0 virt_mode pvh; echo "rc=$?"
echo '$ qvm-prefs --help-properties dom0 (virt_mode entry)'
qvm-prefs --help-properties dom0 | grep -A2 '^virt_mode' || echo "(no virt_mode entry)"
if [ -n "$RPM" ]; then
    rpm -Uvh --oldpackage --replacepkgs "$STOCK" > /dev/null || echo "RESTORE FAILED"
    systemctl restart qubesd; wait_qubesd
    rpm -V qubes-core-dom0; echo "rpm -V exit=$?"
    echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> $D/SWAP.log
fi
echo "$(date -u +%FT%TZ) VMCHECK $LABEL end (boot_id $BOOT)" | tee -a $D/SWAP.log
