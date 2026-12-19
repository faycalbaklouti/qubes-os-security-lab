#!/bin/bash
# REV-1047-BEN-R2, R4.4 lab: one qubes-core-dom0 package (run as root in dom0): dom0's virt_mode, how often qubesd
# opens /sys/hypervisor/guest_type over several reads (kernel audit watch), listings and block attach/detach output,
# and 10 timed runs of each listing. The stock package is restored afterwards.
# usage: arm.sh <label> <rpm>
set -u
D=/root/r2
LABEL=$1
RPM=$2
STOCK=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm
C=$D/results/$LABEL
mkdir -p "$C"
exec > >(tee "$C/arm.log") 2>&1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
wait_qubesd() { for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
[ -f "$STOCK" ] || STOCK=""
echo "$(date -u +%FT%TZ) ARM $LABEL start (installed $(rpm -q qubes-core-dom0); to test: $RPM; boot_id $BOOT)" | tee -a $D/SWAP.log
rpm -Uvh --oldpackage --replacepkgs "$RPM" > /dev/null || { echo "install $RPM failed"; exit 1; }
echo "$(date -u +%FT%TZ) SWAP installed $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> $D/SWAP.log
auditctl -W /sys/hypervisor/guest_type -p r -k gtype > /dev/null 2>&1
auditctl -w /sys/hypervisor/guest_type -p r -k gtype
systemctl restart qubesd; wait_qubesd
PID=$(systemctl show -p MainPID --value qubesd)
echo "== installed: $(rpm -q qubes-core-dom0); qubesd pid $PID"
echo "== kernel: $(cat /sys/hypervisor/guest_type); xen: $(xl info | sed -n 's/^xen_version *: //p')"
MARK=$(date +%s)
sleep 1
echo '$ qvm-prefs dom0 virt_mode   (5 times)'
for i in 1 2 3 4 5; do qvm-prefs dom0 virt_mode; done
echo '$ qubesd-query --empty dom0 admin.vm.property.Get dom0 virt_mode'
qubesd-query --empty dom0 admin.vm.property.Get dom0 virt_mode | tr '\0' ' '; echo
echo '$ qvm-prefs dom0 virt_mode pvh'
qvm-prefs dom0 virt_mode pvh; echo "rc=$?"
sleep 1
echo "== opens of /sys/hypervisor/guest_type by qubesd (pid $PID) over those 7 reads:" \
     "$(journalctl _TRANSPORT=audit --since "@$MARK" --no-pager | grep 'key="gtype"' | grep -c " pid=$PID ")"
auditctl -W /sys/hypervisor/guest_type -p r -k gtype
qvm-block ls > "$C/qvm-block-ls.txt" 2>&1
qvm-pci ls > "$C/qvm-pci-ls.txt" 2>&1
qvm-usb ls > "$C/qvm-usb-ls.txt" 2>&1
qvm-pci ls sys-net sys-usb dom0 > "$C/qvm-pci-ls-attached.txt" 2>&1
{
  qvm-block attach e2e-r2-f1 sys-net:loop1; echo "attach rc=$?"
  qvm-block ls e2e-r2-f1
  qvm-block attach e2e-r2-f1 sys-net:loop1; echo "second attach rc=$?"
  qvm-block detach e2e-r2-f1 sys-net:loop1; echo "detach rc=$?"
  qvm-block ls e2e-r2-f1
} > "$C/block-attach-detach.txt" 2>&1
for t in block pci usb; do
  for i in $(seq 10); do
    s=$(date +%s%N); qvm-$t ls > /dev/null 2>&1; e=$(date +%s%N); echo $(( (e - s) / 1000000 ))
  done | sort -n > "$C/time-$t.txt"
  echo "qvm-$t ls: median $(sed -n 5p "$C/time-$t.txt")-$(sed -n 6p "$C/time-$t.txt") ms, min $(head -1 "$C/time-$t.txt"), max $(tail -1 "$C/time-$t.txt") (n=10)"
done
journalctl -u qubesd --since "@$MARK" --no-pager | grep -E 'Traceback|Error|error' > "$C/journal-errors.txt"
echo "qubesd journal error lines: $(wc -l < "$C/journal-errors.txt")"
if [ -n "$STOCK" ]; then
  rpm -Uvh --oldpackage --replacepkgs "$STOCK" > /dev/null || echo "RESTORE FAILED"
  systemctl restart qubesd; wait_qubesd
  rpm -V qubes-core-dom0; echo "rpm -V exit=$?"
  echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> $D/SWAP.log
fi
echo "$(date -u +%FT%TZ) ARM $LABEL end (boot_id $BOOT)" | tee -a $D/SWAP.log
