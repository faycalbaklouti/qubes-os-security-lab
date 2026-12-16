#!/bin/sh
# Run on the KVM host that ran the OVMF boots. Read only.
echo "== KVM host"
date -u +%FT%TZ
echo "boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "up since $(uptime -s)"
echo "/sys/kernel/mm/ksm/run: $(cat /sys/kernel/mm/ksm/run)"
echo "/etc/tmpfiles.d/ksm.conf:"
cat /etc/tmpfiles.d/ksm.conf
echo "== the BIOS lab of the exposure check on this host"
echo "QEMU process with the lab pidfile: $(pgrep -c -f 'qemu-system-x86_64 .*-pidfile /lab/vm/qubes.pid')"
head -2 /lab/vm/mux/proxy.sh | tail -1
