#!/bin/bash
# EXP-U55-ver run 04: same race from the real sys-net qube on its passed-through e1000e NIC
set -u
SECS=${1:-900}
L=/srv/e2e/u55v; D0=$L/d0; COM1=$L/vm/com1-boot.log
OUT=$L/logs/run04-sysnet.log
exec > >(tee -a "$OUT") 2>&1

echo "=== EXP-U55-ver run 04: sys-net MSI-X enable/disable vs vector-control reads on its second e1000e, budget ${SECS}s ==="
echo "L0 host=$(hostname) L0_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
timeout 120 $D0 'echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; rpm -V xen-hypervisor && echo RPM_V_XEN_HYPERVISOR_CLEAN; xl info | grep -E "^xen_commandline"; xl list; qvm-prefs sys-net | grep -E "^(vcpus|memory|virt_mode|kernel |template|klass)"; qvm-pci list | grep -E "sys-net"'
timeout 120 $D0 'qvm-run --pass-io -u root sys-net "cat > /root/u55v-msix-race && chmod +x /root/u55v-msix-race && sha256sum /root/u55v-msix-race"' < $L/u55v-msix-race
GBDF=$(timeout 60 $D0 "qvm-run --pass-io -u root sys-net 'lspci -D -n -d 8086:10d3 | awk \"{print \\\$1}\" | tail -n 1'" | tr -d '\r\n')
echo "attacker device in sys-net: $GBDF"
timeout 120 $D0 "qvm-run --pass-io -u root sys-net 'uname -r; nproc; lspci -nn -s ${GBDF#0000:}; lspci -vv -s ${GBDF#0000:} | grep -E \"MSI-X|Vector table|Kernel driver\"; echo $GBDF > /sys/bus/pci/drivers/e1000e/unbind && echo E1000E_UNBOUND'"

START_OFF=$(stat -c %s "$COM1")
echo "com1 offset at race start: $START_OFF"
timeout 60 $D0 "qvm-run --pass-io -u root sys-net 'nohup /root/u55v-msix-race $GBDF $SECS 1 > /root/race.log 2>&1 < /dev/null & sleep 3; cat /root/race.log'"
T0=$(date +%s)
VERDICT=NO_CRASH_IN_BUDGET
while :; do
  sleep 10
  NEW=$(tail -c +$((START_OFF + 1)) "$COM1" | tr -cd '[:print:]\n')
  if grep -q -E "Panic on CPU|GENERAL PROTECTION FAULT|FATAL PAGE FAULT|Assertion .* failed" <<<"$NEW"; then
    VERDICT=CRASH_OBSERVED; break
  fi
  LAST=$(timeout 25 $D0 "qvm-run --pass-io -u root sys-net 'tail -n 1 /root/race.log'" 2>/dev/null)
  echo "t=$(( $(date +%s) - T0 ))s guest: ${LAST:-<no answer>}"
  grep -q U55V_DONE <<<"$LAST" && break
  [ $(( $(date +%s) - T0 )) -gt $((SECS + 120)) ] && break
done
sleep 5
echo "wall_sec=$(( $(date +%s) - T0 ))"
echo "=== Xen console output since race start (crash block) ==="
tail -c +$((START_OFF + 1)) "$COM1" | tr -cd '[:print:]\n' | grep -n -E "\(XEN\)" | head -120
echo "VERDICT: $VERDICT"
