#!/bin/bash
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
qvm-shutdown --wait sys-usb 2>&1 | grep -v FutureWarning | tail -2
for i in $(seq 1 60); do s=$(qvm-ls --raw-data --fields STATE sys-whonix); [ "$s" = Running ] && break; sleep 5; done
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM sys-whonix sys-usb sys-net sys-firewall anon-whonix work personal
qvm-prefs anon-whonix memory; qvm-prefs anon-whonix maxmem; qvm-prefs work memory; qvm-prefs work maxmem; qvm-prefs work netvm
qvm-prefs default-dvm template_for_dispvms; qvm-prefs whonix-workstation-18-dvm template_for_dispvms
qvm-features default-dvm | grep -i preload; echo "preload features above (none expected)"
qvm-run --help 2>&1 | grep -E -- "--pass-io|--no-gui|--dispvm" | head -5
qvm-ls --help 2>&1 | grep -i -E "active|format" | head -5
qvm-tags --help 2>&1 | head -5
ls /var/cache/dnf 2>/dev/null | head -3; find / -xdev -name 'qubes-core-dom0-4.4.1-1.96*' 2>/dev/null | head -3
free -m | sed -n 2p; xl info | grep free_memory
