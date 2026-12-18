#!/bin/bash
set -u
N=net-qube
W=<lab>
I=$W/bin/ipmitool
SECS=${1:-300}
READERS=${2:-1}
BIN=${3:-msix-race}
OUT=$W/msix/race-$(date -u +%Y%m%dT%H%M%SZ).log
: > "$OUT"
sync
exec > >(while IFS= read -r l; do printf '%s %s\n' "$(date -u +%T)" "$l" >> "$OUT"; sync "$OUT"; printf '%s\n' "$l"; done) 2>&1
in_net() { timeout 120 qvm-run -p -u root "$N" "$1"; }
echo "=== $BIN: MSI-X enable/disable in $N vs reads on its other vCPU, budget ${SECS}s, readers=$READERS ==="
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
rpm -q xen-hypervisor xen-libs xen-hvm-stubdom-linux qubes-core-dom0
rpm -V xen-hypervisor && echo RPM_V_XEN_HYPERVISOR_CLEAN
xl info | grep -E '^(xen_version|xen_commandline|nr_cpus)'; xl list
qvm-prefs "$N" | grep -E '^(vcpus|memory|virt_mode|kernel |template)'
GBDF=$(in_net "lspci -D -d 8086:1533 | cut -d' ' -f1" | head -n 1)
echo "guest BDF: $GBDF"
in_net "nproc; lspci -vv -s ${GBDF#0000:} | grep -E 'MSI-X|Vector table|PBA|Kernel driver'; [ -e /sys/bus/pci/drivers/igb/$GBDF ] && echo $GBDF > /sys/bus/pci/drivers/igb/unbind && echo IGB_UNBOUND; lspci -k -s ${GBDF#0000:} | grep -E 'driver' || echo NO_DRIVER_BOUND"
$I raw 0x06 0x24 0x04 0x01 0x00 0x10 0x70 0x17 > /dev/null && $I mc watchdog reset > /dev/null
$I mc watchdog get 2>/dev/null | grep -E 'Use|Is|Action|Initial'
echo "$(date -u +%FT%TZ) <lane> armed BMC watchdog (SMS/OS, hard reset, 600 s, petted every 10 s) for the $BIN run; boot_id $(cat /proc/sys/kernel/random/boot_id)" >> <host-change-log>
sync
in_net "nohup /root/$BIN $GBDF $SECS $READERS > /root/race.log 2>&1 < /dev/null & sleep 3; cat /root/race.log"
T0=$(date +%s)
while :; do
    sleep 10
    $I mc watchdog reset > /dev/null 2>&1
    LAST=$(timeout 25 qvm-run -p -u root "$N" 'tail -n 1 /root/race.log' 2>/dev/null)
    echo "t=$(( $(date +%s) - T0 ))s guest: ${LAST:-<no answer>}"
    grep -q MSIX_DONE <<<"$LAST" && break
    [ $(( $(date +%s) - T0 )) -gt $((SECS + 120)) ] && break
done
$I mc watchdog off > /dev/null
$I mc watchdog get 2>/dev/null | grep -E 'Use|Is|Action'
echo "$(date -u +%FT%TZ) <lane> BMC watchdog off after the $BIN run, no host crash in $(( $(date +%s) - T0 )) s" >> <host-change-log>
echo "VERDICT: NO_CRASH_IN_BUDGET wall_sec=$(( $(date +%s) - T0 ))"
