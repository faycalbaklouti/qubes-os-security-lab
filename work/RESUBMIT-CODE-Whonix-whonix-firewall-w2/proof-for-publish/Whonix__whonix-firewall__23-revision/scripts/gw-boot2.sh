#!/bin/bash
## usage (dom0 of aws3-lab, root): gw-boot2.sh LABEL DEB  -- boot check for Whonix/whonix-firewall#23: a template clone
## test-gw-tpl of whonix-gateway-18 gets DEB, test-gw is switched to it and booted with a broken firewall configuration,
## with a capture in sys-firewall from before it starts; then the configuration is fixed and Tor checked.
## Log in /root/kit/LABEL/boot-lockdown.log
set -u
L=$1
DEB=$2
OUT=/root/kit/$L
mkdir -p "$OUT"
cd /root/kit
exec > >(tee "$OUT/boot-lockdown.log") 2>&1
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
r() { local vm=$1 user=$2; shift 2; echo "\$ qvm-run -p -u $user $vm '$*'"; qvm-run --no-gui -p -u "$user" "$vm" "$*" 2>&1 < /dev/null; }
say "environment"
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-core-dom0 | tr '\n' ' ')"
say "write the broken configuration into the gateway's persistent /usr/local, then shut both test qubes down"
r test-gw root "mkdir -p /usr/local/etc/whonix_firewall.d; printf '%s\n' 'INTERNAL_OPEN_PORTS+=\" 91800 \"' > /usr/local/etc/whonix_firewall.d/50_user.conf; cat /usr/local/etc/whonix_firewall.d/50_user.conf"
qvm-shutdown --wait --timeout 120 test-ws < /dev/null; echo "test-ws shutdown: exit $?"
qvm-shutdown --wait --timeout 120 test-gw < /dev/null; echo "test-gw shutdown: exit $?"
say "template clone with the build under test (the shared template stays unchanged)"
qvm-check -q test-gw-tpl 2>/dev/null || { qvm-clone whonix-gateway-18 test-gw-tpl < /dev/null && echo "cloned test-gw-tpl"; }
qvm-run --no-gui -p -u root test-gw-tpl 'cat > /tmp/wf.deb' < "$DEB"
r test-gw-tpl root 'dpkg -i /tmp/wf.deb > /tmp/dpkg.log 2>&1; echo "dpkg -i exit $?"; dpkg-query -W -f="\${Package} \${Version}\n" whonix-firewall; sha256sum /usr/libexec/whonix-firewall/enable-firewall; dpkg --verify whonix-firewall && echo "dpkg --verify clean"'
qvm-shutdown --wait --timeout 120 test-gw-tpl < /dev/null; echo "test-gw-tpl shutdown: exit $?"
qvm-prefs test-gw template test-gw-tpl && echo "test-gw template: $(qvm-prefs test-gw template)"
say "sys-firewall: capture everything from or to the gateway's address"
r sys-firewall root "bash /run/kit/bootcap-start.sh $L"
say "start the gateway and give it 60 s"
qvm-start test-gw < /dev/null; echo "test-gw start: exit $?"
sleep 60
r test-gw root 'echo "vm boot_id=$(cat /proc/sys/kernel/random/boot_id) uptime=$(cut -d" " -f1 /proc/uptime) s"; dpkg-query -W -f="\${Package} \${Version}\n" whonix-firewall; sha256sum /usr/libexec/whonix-firewall/enable-firewall; echo "whonix-firewall.service: $(systemctl is-active whonix-firewall)"; ls /run/anon-firewall/failed.status; journalctl -b -u whonix-firewall --no-pager -q | grep -E "Error|ERROR|Failed|refus" | cut -c1-190 | tail -5; echo "eth0: $(ip -br addr show eth0)"; echo "--- ruleset:"; nft list ruleset'
say "stop the capture: what the gateway sent while it booted locked down"
r sys-firewall root "bash /run/kit/bootcap-stop.sh $L"
qvm-run --no-gui -p -u root sys-firewall "cat /run/kit/$L-boot.pcap" > "$OUT/$L-boot.pcap" 2>/dev/null < /dev/null
say "fix the configuration and restart the service: the firewall loads and Tor connects"
bash kit-install.sh test-gw
r test-gw root "bash /run/kit/gw-recover.sh"
say "control: the same capture for a few seconds now that Tor is connected (shows that the capture sees the gateway's traffic)"
r sys-firewall root "bash /run/kit/bootcap-start.sh $L-control"
r test-gw root "curl.anondist-orig --disable -s --max-time 40 --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip; echo"
sleep 3
r sys-firewall root "bash /run/kit/bootcap-stop.sh $L-control" | grep -E "frames in total|IP packets sent"
qvm-run --no-gui -p -u root sys-firewall "rm -f /run/kit/$L-boot.pcap /run/kit/$L-control-boot.pcap" < /dev/null
say "done"
