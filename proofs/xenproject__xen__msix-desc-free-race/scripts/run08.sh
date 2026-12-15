#!/bin/bash
# run08.sh <tag> <seconds> <sys-net|sys-usb>: MSI-X enable/disable in the qube vs reads of its own
# MSI-X vector control word (msixtbl_addr_to_desc() walking pdev->msi_list while msi_free_irq() frees).
set -u
TAG=${1:?tag}; SECS=${2:-900}; QUBE=${3:-sys-net}
L=<lab>; D0=$L/d0; COM1=$L/vm/com1-boot.log; OUT=$L/logs/run08-$TAG.log
case $QUBE in sys-net) VD=8086:10d3; DRV=e1000e ;; sys-usb) VD=1033:0194; DRV=xhci_hcd ;; *) echo bad qube; exit 1 ;; esac
exec > >(tee -a "$OUT") 2>&1
echo "=== run 08 ($TAG): $QUBE MSI-X enable/disable vs vector-control reads, budget ${SECS}s ==="
echo "L0 boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
timeout 120 $D0 "echo dom0_boot_id=\$(cat /proc/sys/kernel/random/boot_id); xl dmesg | grep -m1 'Xen version'; sha256sum /boot/xen-4.19.6.gz; xl info | grep -E '^xen_commandline'; xl list; qvm-prefs $QUBE | grep -E '^(vcpus|memory|virt_mode|klass)'; qvm-pci list | grep -E '$QUBE' | grep -v 'any device'"
timeout 120 $D0 "qvm-run --pass-io -u root $QUBE 'cat > /root/msix-race && chmod +x /root/msix-race && sha256sum /root/msix-race'" < $L/msix-race
GBDF=$(timeout 60 $D0 "qvm-run --pass-io -u root $QUBE 'lspci -D -n -d $VD | cut -d\" \" -f1 | tail -n 1'" | tr -d '\r\n')
echo "attacker device in $QUBE: $GBDF (driver $DRV unbound first; the attacker is root in the qube)"
timeout 120 $D0 "qvm-run --pass-io -u root $QUBE 'uname -r; nproc; lspci -nn -s ${GBDF#0000:}; lspci -vv -s ${GBDF#0000:} | grep -E \"MSI-X|Vector table\"; echo $GBDF > /sys/bus/pci/drivers/$DRV/unbind && echo DRIVER_UNBOUND'"
START_OFF=$(stat -c %s "$COM1")
echo "com1 offset at race start: $START_OFF"
timeout 60 $D0 "qvm-run --pass-io -u root $QUBE 'nohup /root/msix-race $GBDF $SECS 1 > /root/race.log 2>&1 < /dev/null & sleep 3; cat /root/race.log'"
T0=$(date +%s); VERDICT=NO_CRASH_IN_BUDGET
while :; do
  sleep 10
  NEW=$(tail -c +$((START_OFF + 1)) "$COM1" | tr -cd '[:print:]\n')
  if grep -q -E "Panic on CPU|GENERAL PROTECTION FAULT|FATAL PAGE FAULT|Assertion .* failed" <<<"$NEW"; then VERDICT=CRASH_OBSERVED; break; fi
  LAST=$(timeout 25 $D0 "qvm-run --pass-io -u root $QUBE 'tail -n 1 /root/race.log'" 2>/dev/null)
  echo "t=$(( $(date +%s) - T0 ))s guest: ${LAST:-<no answer>}"
  grep -q MSIX_DONE <<<"$LAST" && break
  [ $(( $(date +%s) - T0 )) -gt $((SECS + 120)) ] && break
done
sleep 5
echo "wall_sec=$(( $(date +%s) - T0 ))"
echo "=== Xen console output since race start ==="
tail -c +$((START_OFF + 1)) "$COM1" | tr -cd '[:print:]\n' | grep -n -E "\(XEN\)" | head -120
if [ $VERDICT = NO_CRASH_IN_BUDGET ]; then
  echo "=== after the race: host and qube still answer ==="
  timeout 60 $D0 "xl list; qvm-run --pass-io -u root $QUBE 'tail -n 3 /root/race.log; echo $GBDF > /sys/bus/pci/drivers/$DRV/bind && echo DRIVER_REBOUND; lspci -k -s ${GBDF#0000:} | grep driver'"
fi
echo "VERDICT: $VERDICT"
