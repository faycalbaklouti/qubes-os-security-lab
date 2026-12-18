#!/bin/bash
set -u
W=<lab>
I=$W/bin/ipmitool
U=usb-qube
BDF=0000:08:00.3
mkdir -p "$W/usb"
M=$W/usb/hidden-$(date -u +%Y%m%dT%H%M%SZ).log
: > "$M"
sync
mark() { echo "$(date -u +%FT%T.%3NZ) $*" >> "$M"; sync; }
pet() { $I mc watchdog reset > /dev/null 2>&1; }
mark "START host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
{ cat /proc/cmdline; for d in 08:00.3 08:00.4 09:00.0; do lspci -k -s $d | grep -E 'driver'; done; lsusb; xl pci-assignable-list; } >> "$M" 2>&1
sync
( while :; do xl dmesg > "$W/usb/xen-ring.cur" 2>&1; dmesg > "$W/usb/dom0-ring.cur" 2>&1; sync; sleep 1; done ) &
RL=$!
$I raw 0x06 0x24 0x04 0x01 0x00 0x10 0x28 0x23 > /dev/null && $I mc watchdog reset > /dev/null
mark "WATCHDOG armed: $($I mc watchdog get 2>/dev/null | grep -E 'Is:|Action|Initial' | tr -s ' ' | tr '\n' ';')"
echo "$(date -u +%FT%TZ) <lane> USB qube start with 08:00.3 hidden from dom0 at boot; BMC watchdog armed (900 s); markers in $M" >> <host-change-log>
sync
mark "H4 begin: qvm-start $U (controller never bound to a dom0 driver in this boot)"
timeout 300 qvm-start "$U" >> "$M" 2>&1
mark "H4 qvm-start rc=$?"
pet
timeout 120 qvm-run -p -u root "$U" 'uname -r; lspci -nnk | grep -i -A3 usb; lsusb; lsusb -t; grep -i xhci /proc/interrupts; dmesg | grep -i -E "xhci|usb [0-9]|hub" | head -40; rpm -q qubes-usb-proxy' >> "$M" 2>&1
mark "H4 guest view rc=$?"
qvm-usb list >> "$M" 2>&1
mark "H4 qvm-usb list rc=$?"
pet
mark "H5 begin: shut down $U"
timeout 180 qvm-shutdown --wait "$U" >> "$M" 2>&1
mark "H5 rc=$?"
$I mc watchdog off > /dev/null
mark "WATCHDOG off"
kill "$RL"
echo "$(date -u +%FT%TZ) <lane> USB qube start with the controller hidden at boot finished without a reset" >> <host-change-log>
mark "END"
