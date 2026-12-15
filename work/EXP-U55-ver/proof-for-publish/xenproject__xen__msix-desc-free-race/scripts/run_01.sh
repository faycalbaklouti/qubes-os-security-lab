#!/bin/bash
# EXP-U55-ver run 01: msixtbl_addr_to_desc() vs msi_free_irq() race from the real sys-usb qube
# usage (on the L0 host): run_01.sh <tag> <seconds> <readers>
set -u
TAG=${1:?tag}; SECS=${2:-900}; READERS=${3:-1}
L=/srv/lab; D0=$L/d0; COM1=$L/vm/com1-boot.log
OUT=$L/logs/run01-$TAG.log
BDF_GUEST=0000:00:06.0
exec > >(tee -a "$OUT") 2>&1

echo "=== EXP-U55-ver run 01 ($TAG): sys-usb MSI-X enable/disable vs vector-control reads, budget ${SECS}s, readers=$READERS ==="
echo "L0 host=$(hostname) L0_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
for i in $(seq 1 90); do timeout 20 $D0 true 2>/dev/null && break; sleep 10; done
for i in $(seq 1 90); do timeout 30 $D0 'qvm-check --quiet --running sys-usb' 2>/dev/null && break; sleep 10; done
timeout 120 $D0 'echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; rpm -q xen-hypervisor xen-libs xen-hvm-stubdom-linux qubes-core-dom0 libvirt-daemon-driver-libxl; rpm -V xen-hypervisor && echo RPM_V_XEN_HYPERVISOR_CLEAN; sha256sum /boot/xen-4.19.6.gz; xl info | grep -E "^(xen_version|xen_extra|virt_caps|xen_commandline|nr_cpus)"; xl list; qvm-prefs sys-usb | grep -E "^(vcpus|memory|virt_mode|kernel |template|klass)"; qvm-pci list | grep -E "00_11.0|00_10.0|00_03.0"; xl pci-list sys-usb 2>&1 | head -3'

echo "--- copy reproducer into sys-usb (sha256 must match the build) ---"
timeout 120 $D0 'qvm-run --pass-io -u root sys-usb "cat > /root/u55v-msix-race && chmod +x /root/u55v-msix-race && sha256sum /root/u55v-msix-race"' < $L/u55v-msix-race

echo "--- sys-usb view of the passed-through xHCI, then unbind its driver (attacker is root in sys-usb) ---"
timeout 120 $D0 "qvm-run --pass-io -u root sys-usb 'uname -r; nproc; lspci -nn -s ${BDF_GUEST#0000:}; lspci -vv -s ${BDF_GUEST#0000:} | grep -E \"MSI-X|Vector table|PBA|Region 0|Kernel driver\"; echo $BDF_GUEST > /sys/bus/pci/drivers/xhci_hcd/unbind && echo XHCI_UNBOUND; lspci -vv -s ${BDF_GUEST#0000:} | grep -E \"MSI-X|Kernel driver\" || true'"

START_OFF=$(stat -c %s "$COM1")
echo "com1 offset at race start: $START_OFF"
timeout 60 $D0 "qvm-run --pass-io -u root sys-usb 'nohup /root/u55v-msix-race $BDF_GUEST $SECS $READERS > /root/race.log 2>&1 < /dev/null & sleep 3; cat /root/race.log'"
T0=$(date +%s)
VERDICT=NO_CRASH_IN_BUDGET
while :; do
  sleep 10
  NEW=$(tail -c +$((START_OFF + 1)) "$COM1" | tr -cd '[:print:]\n')
  if grep -q -E "Panic on CPU|GENERAL PROTECTION FAULT|FATAL PAGE FAULT|Assertion .* failed" <<<"$NEW"; then
    VERDICT=CRASH_OBSERVED; break
  fi
  LAST=$(timeout 25 $D0 "qvm-run --pass-io -u root sys-usb 'tail -n 1 /root/race.log'" 2>/dev/null)
  echo "t=$(( $(date +%s) - T0 ))s guest: ${LAST:-<no answer>}"
  grep -q U55V_DONE <<<"$LAST" && break
  [ $(( $(date +%s) - T0 )) -gt $((SECS + 120)) ] && break
done
sleep 5
echo "wall_sec=$(( $(date +%s) - T0 ))"
echo "=== Xen console output since race start (crash block) ==="
tail -c +$((START_OFF + 1)) "$COM1" | tr -cd '[:print:]\n' | grep -n -E "\(XEN\)" | head -120
echo "VERDICT: $VERDICT"
