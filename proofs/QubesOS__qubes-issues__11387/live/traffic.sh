#!/bin/bash
# Real traffic through a NetVM built from template $1:
#   e2e-qig-cl (Fedora client, qvm-firewall: accept 203.0.113.9 only, drop the rest)
#     -> e2e-qig-gw (AppVM on the Gentoo template under test, provides_network)
#       -> e2e-qig-up (Fedora "uplink" qube, provides_network, tcpdump on its vif = what leaves the NetVM)
set -u
GWT=$1; TAG=$2; L=/root/e2e/QI-fix
echo "######## $TAG: NetVM template $GWT  ($(date -u)) boot_id $(cat /proc/sys/kernel/random/boot_id)"
for q in e2e-qig-cl e2e-qig-gw e2e-qig-up; do qvm-shutdown -q --wait --force $q 2>/dev/null; qvm-remove -q -f $q 2>/dev/null; done
qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop provides_network=True --prop netvm= --prop memory=400 --prop maxmem=0 --prop qrexec_timeout=600 e2e-qig-up
qvm-create -q --class AppVM --template $GWT --label red --prop provides_network=True --prop netvm=e2e-qig-up --prop memory=500 --prop maxmem=0 --prop qrexec_timeout=600 e2e-qig-gw
qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm=e2e-qig-gw --prop memory=400 --prop maxmem=0 --prop qrexec_timeout=600 e2e-qig-cl
qvm-firewall e2e-qig-cl reset
qvm-firewall e2e-qig-cl add accept dsthost=203.0.113.9
qvm-firewall e2e-qig-cl add drop
qvm-firewall e2e-qig-cl del --rule-no 0
echo "+ qvm-firewall e2e-qig-cl list"; qvm-firewall e2e-qig-cl list
qvm-start -q e2e-qig-up || { echo "ABORT up"; exit 1; }
echo "+ qvm-start e2e-qig-gw"; qvm-start e2e-qig-gw 2>&1; echo "exit=$?"
G() { qvm-run -q -u root --pass-io --no-gui e2e-qig-gw "$1" 2>&1; }
echo "+ [gw] systemctl is-active qubes-network qubes-iptables qubes-antispoof qubes-firewall"; G "systemctl is-active qubes-network qubes-iptables qubes-antispoof qubes-firewall | paste -sd' '"
echo "+ [gw] sysctl net.ipv4.ip_forward; command -v nft"; G "sysctl net.ipv4.ip_forward; command -v nft || echo 'nft: not found'"
echo "+ [gw] ls /etc/xen/scripts/vif-route-qubes"; G "ls -l /etc/xen/scripts/vif-route-qubes"
echo "+ [gw] nft list ruleset (tables/chains)"; G "nft list ruleset 2>&1 | grep -E '^table|chain|policy' | head -30"
qvm-run -q -u root --pass-io --no-gui e2e-qig-up "cat > /root/sniff.py" < $L/sniff.py
qvm-run -q -u root --pass-io --no-gui e2e-qig-up "systemd-run --unit=e2e-sniff --collect /bin/sh -c 'python3 /root/sniff.py 150 /root/cap.pcap > /root/sniff.txt 2> /root/sniff.err'; sleep 2; systemctl is-active e2e-sniff"
sleep 3
echo "+ qvm-start e2e-qig-cl"; qvm-start e2e-qig-cl 2>&1; echo "exit=$?"
C() { qvm-run -q --pass-io --no-gui e2e-qig-cl "$1" 2>&1; }
echo "+ [client] ip -4 addr show eth0; ip route"; C "ip -4 -br addr; ip route"
echo "+ [client] ping -c3 -W2 198.51.100.7   (blocked by the qube's firewall rules)"; C "ping -n -c3 -W2 198.51.100.7 | tail -2"
echo "+ [client] curl -m4 http://198.51.100.7/   (blocked)"; C "curl -s -m4 -o /dev/null http://198.51.100.7/; echo curl-exit=\$?"
echo "+ [client] ping -c3 -W2 203.0.113.9   (allowed)"; C "ping -n -c3 -W2 203.0.113.9 | tail -2"
sleep 2
echo "+ [gw] ip -s link (interfaces and counters)"; G "ip -br link; cat /proc/net/dev | grep -E 'eth0|vif'"
echo "+ [up] packets seen on the uplink qube's interfaces (what left the NetVM): python3 sniff.py (AF_PACKET)"
qvm-run -q -u root --pass-io --no-gui e2e-qig-up "systemctl stop e2e-sniff; sleep 1; cat /root/sniff.err; ip -br link | grep vif; echo '--- captured IPv4 packets:'; cat /root/sniff.txt; echo '--- end ('\$(grep -c . /root/sniff.txt)' lines)'" 2>&1
qvm-run -q -u root --pass-io --no-gui e2e-qig-up "cat /root/cap.pcap" > $L/$TAG-uplink.pcap 2>/dev/null
echo "+ [dom0] libxl log for the client's vif"; grep -E "e2e-qig-cl|vif" /var/log/libvirt/libxl/libxl-driver.log 2>/dev/null | grep -i -E "error|fail|hotplug" | tail -5
echo "+ [gw] tail /var/log/xen/xldevd.log (backend hotplug of the client's vif)"; G "tail -8 /var/log/xen/xldevd.log 2>&1"
echo "+ [gw] nft list chain ip qubes forward; nft list chain ip qubes-firewall (if present)"; G "nft list chain ip qubes forward 2>&1 | head -20; nft list table ip qubes-firewall 2>&1 | head -25"
echo "+ [gw] journalctl -u qubes-network-uplink@eth0 -u qubes-firewall"; G "journalctl -b --no-pager -u qubes-network-uplink@eth0 -u qubes-firewall 2>&1 | tail -12"
echo "+ [gw] journal: vif/hotplug/network errors"; G "journalctl -b --no-pager 2>/dev/null | grep -i -E 'vif|hotplug|nft|iptables|qubes-network|qubes-firewall' | grep -v -i 'audit' | tail -15"
for q in e2e-qig-cl e2e-qig-gw e2e-qig-up; do qvm-shutdown -q --wait --force $q 2>/dev/null; done
for q in e2e-qig-cl e2e-qig-gw e2e-qig-up; do qvm-remove -q -f $q; done
echo "######## $TAG done"
