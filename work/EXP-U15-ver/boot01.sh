#!/bin/bash
# EXP-U15-ver, finding 01, boot check: start the gateway with a broken firewall configuration. The firewall then
# fails at boot and the lockdown runs before the network is configured.
# usage: boot01.sh LABEL      (run as root in dom0 of the private lab)
set -u
L=$1
OUT=/root/completion-20261212/EXP-U15-ver/$L; mkdir -p $OUT
cd /root/completion-20261212/EXP-U15-ver
exec > >(tee $OUT/boot-lockdown.log) 2>&1
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
r() { local vm=$1 user=$2; shift 2; echo "\$ qvm-run -p -u $user $vm '$*'"; qvm-run --no-gui -p -u $user $vm "$*" 2>&1 < /dev/null; }
say "environment (nested Qubes OS lab under KVM, KSM on at L0)"
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-core-dom0 | tr '\n' ' ')"
say "write the broken configuration into the gateway's persistent /usr/local, then shut the gateway down"
qvm-check -q --running anon-whonix && qvm-shutdown --wait anon-whonix < /dev/null
r sys-whonix root "mkdir -p /usr/local/etc/whonix_firewall.d; printf '%s\n' 'INTERNAL_OPEN_PORTS+=\" 91800 \"' > /usr/local/etc/whonix_firewall.d/50_user.conf; cat /usr/local/etc/whonix_firewall.d/50_user.conf"
qvm-shutdown --wait sys-whonix < /dev/null; echo "sys-whonix shutdown: exit $?"
say "sys-firewall: capture everything from or to the gateway's address"
r sys-firewall root "bash /run/u15/bootcap-start.sh $L"
say "start the gateway and give it 60 s"
qvm-start sys-whonix < /dev/null; echo "sys-whonix start: exit $?"
sleep 60
r sys-whonix root 'echo "vm boot_id=$(cat /proc/sys/kernel/random/boot_id) uptime=$(cut -d" " -f1 /proc/uptime) s"; dpkg-query -W -f="\${Package} \${Version}\n" whonix-firewall; sha256sum /usr/libexec/whonix-firewall/enable-firewall; echo "whonix-firewall.service: $(systemctl is-active whonix-firewall)"; ls /run/anon-firewall/failed.status; journalctl -b -u whonix-firewall --no-pager -q | grep -E "Error|ERROR|Failed|refus" | cut -c1-190 | tail -5; echo "eth0: $(ip -br addr show eth0)"; echo "--- ruleset:"; nft list ruleset'
say "stop the capture: what the gateway sent while it booted locked down"
r sys-firewall root "bash /run/u15/bootcap-stop.sh $L"
qvm-run --no-gui -p -u root sys-firewall "cat /run/u15/$L-boot.pcap" > $OUT/$L-boot.pcap 2>/dev/null < /dev/null
say "fix the configuration and restart the service: the firewall loads and Tor connects"
qvm-run --no-gui -p -u root sys-whonix 'mkdir -p /run/u15/out && chmod 755 /run/u15 && chmod 1777 /run/u15/out && tar -x -C /run/u15 && chmod 755 /run/u15/*.sh /run/u15/*.py' < kit01.tar
r sys-whonix root "bash /run/u15/gw-recover.sh"
say "control: the same capture for a few seconds now that Tor is connected (shows that the capture sees the gateway's traffic)"
r sys-firewall root "bash /run/u15/bootcap-start.sh $L-control"
r sys-whonix root "curl.anondist-orig --disable -s --max-time 40 --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip; echo"
sleep 3
r sys-firewall root "bash /run/u15/bootcap-stop.sh $L-control" | grep -E "frames in total|IP packets sent"
say "done"
