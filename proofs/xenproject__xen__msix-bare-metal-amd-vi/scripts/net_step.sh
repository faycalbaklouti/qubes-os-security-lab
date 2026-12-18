#!/bin/bash
set -u
W=<lab>
I=$W/bin/ipmitool
N=net-qube
mkdir -p "$W/msix"
M=$W/msix/net-steps-$(date -u +%Y%m%dT%H%M%SZ).log
: > "$M"
sync
mark() { echo "$(date -u +%FT%T.%3NZ) $*" >> "$M"; sync; }
pet() { $I mc watchdog reset > /dev/null 2>&1; }
( while :; do xl dmesg > "$W/msix/xen-ring.cur" 2>&1; dmesg > "$W/msix/dom0-ring.cur" 2>&1; sync; sleep 1; done ) &
RL=$!
$I raw 0x06 0x24 0x04 0x01 0x00 0x10 0x28 0x23 > /dev/null && $I mc watchdog reset > /dev/null
mark "START host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) watchdog: $($I mc watchdog get 2>/dev/null | grep -E 'Use|Is:|Action|Initial' | tr -s ' ' | tr '\n' ';')"
echo "$(date -u +%FT%TZ) <lane> I210 07:00.0 steps started (net qube, stale MSI-X entry), BMC watchdog armed (SMS/OS, hard reset, 900 s), markers in $M" >> <host-change-log>
sync

mark "N1 begin: create the net qube and assign 07:00.0"
bash "$W/net_qube.sh" setup >> "$M" 2>&1
mark "N1 rc=$?"
pet
mark "N2 begin: start the net qube (dom0 releases 07:00.0 to pciback, reset, HVM start)"
bash "$W/net_qube.sh" start >> "$M" 2>&1
mark "N2 rc=$?"
pet
mark "N3 begin: stale MSI-X entry test"
bash "$W/msix_stale_run.sh" >> "$M" 2>&1
mark "N3 rc=$?"
pet
mark "N4 begin: shut down the net qube"
timeout 180 qvm-shutdown --wait "$N" >> "$M" 2>&1
mark "N4 rc=$?"
{ lspci -k -s 07:00.0 | grep driver; ip -br link show enp7s0; } >> "$M" 2>&1
pet
mark "N5 begin: start the net qube again for the race run"
bash "$W/net_qube.sh" start >> "$M" 2>&1
mark "N5 rc=$?"
$I mc watchdog off > /dev/null
mark "WATCHDOG off: $($I mc watchdog get 2>/dev/null | grep -E 'Is:' | tr -s ' ')"
kill "$RL"
echo "$(date -u +%FT%TZ) <lane> I210 steps finished without a reset; watchdog off; net qube running with 07:00.0 for the race run" >> <host-change-log>
mark "END"
