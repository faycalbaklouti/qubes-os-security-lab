#!/bin/bash
set -u
W=<lab>
I=$W/bin/ipmitool
N=net-qube
M=$W/msix/net-steps2-$(date -u +%Y%m%dT%H%M%SZ).log
: > "$M"
sync
mark() { echo "$(date -u +%FT%T.%3NZ) $*" >> "$M"; sync; }
pet() { $I mc watchdog reset > /dev/null 2>&1; }
( while :; do xl dmesg > "$W/msix/xen-ring.cur" 2>&1; dmesg > "$W/msix/dom0-ring.cur" 2>&1; sync; sleep 1; done ) &
RL=$!
$I raw 0x06 0x24 0x04 0x01 0x00 0x10 0x28 0x23 > /dev/null && $I mc watchdog reset > /dev/null
mark "START boot_id=$(cat /proc/sys/kernel/random/boot_id) watchdog: $($I mc watchdog get 2>/dev/null | grep -E 'Is:|Action' | tr -s ' ' | tr '\n' ';')"
echo "$(date -u +%FT%TZ) <lane> stale MSI-X entry rerun with driver_override cleared before dom0 binds igb; BMC watchdog armed (900 s); markers in $M" >> <host-change-log>
mark "N3b begin: stale MSI-X entry test, dom0 binds igb after the forced detach"
bash "$W/msix_stale_run.sh" >> "$M" 2>&1
mark "N3b rc=$?"
pet
mark "N4b begin: shut down the net qube"
timeout 180 qvm-shutdown --wait "$N" >> "$M" 2>&1
mark "N4b rc=$?"
{ lspci -k -s 07:00.0 | grep driver; cat /sys/bus/pci/devices/0000:07:00.0/driver_override; ip -br link show enp7s0; } >> "$M" 2>&1
pet
mark "N5b begin: start the net qube again for the race run"
bash "$W/net_qube.sh" start >> "$M" 2>&1
mark "N5b rc=$?"
$I mc watchdog off > /dev/null
mark "WATCHDOG off: $($I mc watchdog get 2>/dev/null | grep -E 'Is:' | tr -s ' ')"
kill "$RL"
mark "END"
