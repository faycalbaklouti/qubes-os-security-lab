#!/bin/bash
L=/root/completion-20261212/IF10
exec > >(tee -a $L/03-guestcheck.log) 2>&1
echo "== 03-guestcheck $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
qvm-run -p -u root e2e-if10-hvm 'uname -r; lsmod | grep -E "netfront|8139" ; modinfo -F filename xen_netfront 2>&1; grep -E "CONFIG_XEN_NETDEV_FRONTEND|CONFIG_8139CP" /boot/config-$(uname -r) /lib/modules/$(uname -r)/config 2>/dev/null; zcat /proc/config.gz 2>/dev/null | grep -E "XEN_NETDEV_FRONTEND|8139CP"; for b in dhclient udhcpc dhcpcd networkctl nmcli; do printf "%s=%s\n" $b "$(command -v $b)"; done; systemctl is-enabled NetworkManager systemd-networkd 2>&1' 2>&1
SXID=$(xl domid e2e-if10-hvm-dm); VMP=$(xenstore-read /local/domain/$(xl domid e2e-if10-hvm)/vm)
echo "-- dm-argv qubes-net"; for k in $(xenstore-list $VMP/image/dm-argv); do xenstore-read $VMP/image/dm-argv/$k; done | grep -E 'qubes-net|nic|netdev|rtl|e1000'
echo "== end"
