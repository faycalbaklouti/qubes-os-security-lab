#!/bin/bash
set -u
W=<lab>
I=$W/bin/ipmitool
U=usb-qube
BDF=0000:08:00.3
X=$W/xtf/tests/example/test-pv64-example
mkdir -p "$W/usb"
M=$W/usb/steps-$(date -u +%Y%m%dT%H%M%SZ).log
: > "$M"
sync
mark() { echo "$(date -u +%FT%T.%3NZ) $*" >> "$M"; sync; }
state() {
    {
        echo "--- state: $1"
        lspci -k -s "${BDF#0000:}" | grep -E 'driver'
        lspci -vv -s "${BDF#0000:}" | grep -E 'Control:|Status:|MSI-X:|LnkSta:' | head -6
        xl pci-assignable-list
        xl dmesg | tail -n 15
        dmesg | tail -n 15
    } >> "$M" 2>&1
    sync
}
pet() { $I mc watchdog reset > /dev/null 2>&1; }

mark "START host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q xen-hypervisor xen-hvm-stubdom-linux qubes-core-dom0 libvirt-daemon-driver-libxl kernel >> "$M" 2>&1
cat /sys/bus/pci/devices/$BDF/reset_method >> "$M" 2>&1
state "before"
( while :; do xl dmesg > "$W/usb/xen-ring.cur" 2>&1; dmesg > "$W/usb/dom0-ring.cur" 2>&1; sync; sleep 1; done ) &
RL=$!
$I raw 0x06 0x24 0x04 0x01 0x00 0x10 0x28 0x23 > /dev/null && $I mc watchdog reset > /dev/null
mark "WATCHDOG armed: $($I mc watchdog get 2>/dev/null | grep -E 'Use|Is:|Action|Initial' | tr -s ' ' | tr '\n' ';')"
echo "$(date -u +%FT%TZ) <lane> stepwise xHCI 08:00.3 retest started, BMC watchdog armed (SMS/OS, hard reset, 900 s), markers in $M" >> <host-change-log>
sync

mark "S1 begin: xl pci-assignable-add $BDF (dom0 unbinds xhci_hcd, binds xen-pciback)"
xl pci-assignable-add "$BDF" >> "$M" 2>&1
mark "S1 rc=$?"
sleep 5
state "after S1"
pet
mark "S1 survived 5 s"

mark "S2 begin: reset through sysfs (method $(cat /sys/bus/pci/devices/$BDF/reset_method))"
echo 1 > /sys/bus/pci/devices/$BDF/reset
mark "S2 rc=$?"
sleep 5
state "after S2"
pet
mark "S2 survived 5 s"

mark "S3 begin: PV test domain (XTF example) with $BDF assigned, no driver in the guest"
printf 'name = "pv-test-domain"\ntype = "pv"\nkernel = "%s"\nmemory = 128\nvcpus = 1\npci = [ "%s" ]\non_reboot = "destroy"\n' "$X" "$BDF" > "$W/usb/pvpt.cfg"
rm -f /var/log/xen/console/guest-pv-test-domain.log
xl create "$W/usb/pvpt.cfg" >> "$M" 2>&1
mark "S3 create rc=$?"
sleep 5
xl list >> "$M" 2>&1
cat /var/log/xen/console/guest-pv-test-domain.log >> "$M" 2>&1
xl destroy pv-test-domain >> "$M" 2>&1
mark "S3 destroyed"
sleep 5
state "after S3"
pet
mark "S3 survived 5 s"

mark "S4 begin: qvm-start $U (HVM, stub domain, guest xhci_hcd)"
timeout 300 qvm-start "$U" >> "$M" 2>&1
mark "S4 qvm-start rc=$?"
pet
timeout 120 qvm-run -p -u root "$U" 'uname -r; lspci -nnk | grep -i -A3 usb; lsusb; lsusb -t; grep -i xhci /proc/interrupts; dmesg | grep -i -E "xhci|usb [0-9]|hub" | head -40; rpm -q qubes-usb-proxy' >> "$M" 2>&1
mark "S4 guest view rc=$?"
qvm-usb list >> "$M" 2>&1
mark "S4 qvm-usb list rc=$?"
state "after S4"
pet
mark "S4 survived"

mark "S5 begin: shut down $U, return $BDF to dom0"
timeout 180 qvm-shutdown --wait "$U" >> "$M" 2>&1
mark "S5 shutdown rc=$?"
sleep 3
if [ "$(basename "$(readlink -f /sys/bus/pci/devices/$BDF/driver)")" != xhci_hcd ]; then
    xl pci-assignable-remove -r "$BDF" >> "$M" 2>&1
    mark "S5 assignable-remove -r rc=$?"
fi
sleep 3
state "after S5"
lsusb >> "$M" 2>&1
pet
mark "S5 done"

$I mc watchdog off > /dev/null
mark "WATCHDOG off: $($I mc watchdog get 2>/dev/null | grep -E 'Is:' | tr -s ' ')"
kill "$RL"
echo "$(date -u +%FT%TZ) <lane> stepwise xHCI retest finished without a reset; watchdog off; 08:00.3 driver $(basename "$(readlink -f /sys/bus/pci/devices/$BDF/driver)")" >> <host-change-log>
mark "END"
cat "$M"
