#!/bin/bash
set -u
N=net-qube
DEV=0000:07:00.0
STALE=4
W=<lab>
OUT=$W/msix/stale-$(date -u +%Y%m%dT%H%M%SZ).log
: > "$OUT"
sync
exec > >(while IFS= read -r l; do printf '%s %s\n' "$(date -u +%T)" "$l" >> "$OUT"; sync "$OUT"; printf '%s\n' "$l"; done) 2>&1
in_net() { timeout 120 qvm-run -p -u root "$N" "$1"; }
irqs() { echo "dom0 enp7s0 interrupts: $(grep -E 'enp7s0' /proc/interrupts | awk '{s=0; for (i = 2; i <= 9; i++) s += $i; printf "%s=%d ", $NF, s}')"; }
traffic() { ping -6 -c 40 -i 0.05 -W 1 -I enp7s0 ff02::1 > /dev/null 2>&1; echo "ping rc=$?"; }
xen_state() {
    echo "--- Xen state: $1 ---"
    xl dmesg -c > /dev/null; xl debug-key Q; xl debug-key M; xl debug-key i; sleep 2; xl dmesg > "$W/msix/keys.txt"
    line=$(grep -E "0000:07:00.0" "$W/msix/keys.txt" | head -n 1); echo "$line"
    for q in $(echo "$line" | sed -n "s/.*MSIs < \([0-9 ]*\)>.*/\1/p"); do
        grep -E "MSI-X +$q vec" "$W/msix/keys.txt"; grep -E "IRQ: *$q vec" "$W/msix/keys.txt" | cut -c1-170
    done
}
echo "=== stale MSI-X table entry after xl pci-detach -f; old owner $N (HVM, stub domain), new owner dom0 (igb) ==="
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
rpm -q xen-hypervisor xen-libs xen-hvm-stubdom-linux qubes-core-dom0 libvirt-daemon-driver-libxl
rpm -V xen-hypervisor && echo RPM_V_XEN_HYPERVISOR_CLEAN
xl info | grep -E '^(xen_version|xen_commandline)'; xl list; xl dmesg | grep -E 'AMD-Vi|Interrupt remapping|I/O virtualisation' | head -5
GBDF=$(in_net "lspci -D -d 8086:1533 | cut -d' ' -f1" | head -n 1)
echo "guest BDF: $GBDF"
echo "=== 1. old owner (root in $N): unbind igb, bind one vector (entry $STALE) ==="
S=$(in_net "echo $GBDF > /sys/bus/pci/drivers/igb/unbind && echo IGB_UNBOUND_IN_OLD_OWNER; /root/msix-stale setup $GBDF $STALE"); echo "$S"
BIR=$(echo "$S" | sed -n 's/.* bir=\([0-9]*\) .*/\1/p'); TOFF=$(echo "$S" | sed -n 's/.* table_off=\(0x[0-9a-f]*\) .*/\1/p')
echo "bir=$BIR table_off=$TOFF"
xen_state "old owner holds the device, entry $STALE bound"
echo "=== 2. dom0 admin: xl pci-detach -f $N $DEV (the old owner keeps running) ==="
xl pci-detach -f "$N" "$DEV"; echo "pci_detach_rc=$?"; xl list | grep -E "$N"; xl pci-assignable-list
xen_state "after xl pci-detach -f"
echo "=== 3. dom0 takes the device back and binds igb ==="
xl pci-assignable-remove "$DEV"; echo "assignable_remove_rc=$?"
echo "driver_override before: [$(cat /sys/bus/pci/devices/$DEV/driver_override)]"
echo > "/sys/bus/pci/devices/$DEV/driver_override"; echo "driver_override cleared rc=$? now [$(cat /sys/bus/pci/devices/$DEV/driver_override)]"
echo "$DEV" > /sys/bus/pci/drivers/igb/bind; echo "bind_rc=$?"
sleep 8; lspci -k -s 07:00.0 | grep -E 'driver'; ip -br link show enp7s0; ip -br -6 addr show enp7s0
xen_state "dom0 owns and uses the device"
echo "=== 4. baseline: link-local multicast pings on enp7s0, nothing masked ==="
irqs; traffic; irqs
echo "=== 5. old owner reads vector control of entries 0-4 through its old table address ==="
in_net "/root/msix-stale read $GBDF $BIR $TOFF 0 5"
echo "=== 6. old owner writes mask=1 to entries 0-4 ==="
in_net "/root/msix-stale write $GBDF $BIR $TOFF 0 5 1"
xen_state "after the old owner's stale mask write"
echo "=== 7. pings while the old owner holds the entries masked ==="
irqs; traffic; irqs
echo "=== 8. old owner writes mask=0 to entries 0-4 ==="
in_net "/root/msix-stale write $GBDF $BIR $TOFF 0 5 0"
irqs; traffic; irqs
xen_state "after the old owner's stale unmask write"
dmesg | grep -E 'igb 0000:07:00.0|enp7s0' | tail -n 12
echo "RUN_STALE_DONE $(date -u +%FT%TZ)"
