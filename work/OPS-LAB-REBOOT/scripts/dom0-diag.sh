#!/bin/bash
# OPS-LAB-REBOOT (resume): read-only diagnosis in dom0 (system-qube start timeline, sys-firewall uplink, mux logins); changes nothing.
export LC_ALL=C
sec() { printf '\n### %s\n' "$*"; }

sec "dom0 now"
echo "boot_id: $(cat /proc/sys/kernel/random/boot_id)  now: $(date -u +%FT%TZ)"
uptime

sec "qubes-vm@ units of the system qubes, this boot (journal, full)"
journalctl -b 0 --no-pager -o short-iso -u qubes-vm@sys-net -u qubes-vm@sys-firewall -u qubes-vm@sys-usb -u qubes-vm@sys-whonix | cut -c1-230

sec "qubesd lines about the system qubes, 21:59-22:10 UTC"
journalctl -b 0 --no-pager -o short-iso -u qubesd --since "2026-12-12 21:59:00 UTC" --until "2026-12-12 22:10:00 UTC" | grep -E 'sys-(net|firewall|usb|whonix)' | cut -c1-230 | head -40

sec "VM kernel boots on the guest consoles (xenconsoled timestamps), last 4 per qube"
for v in sys-net sys-firewall sys-usb sys-whonix; do
  echo "-- $v"
  grep -a -E '\] Linux version' /var/log/xen/console/guest-$v.log | tail -4 | cut -c1-100
done

sec "sys-net console: qubes-network-uplink@eth0 lines, last 6"
grep -a -E 'qubes-network-uplink@eth0' /var/log/xen/console/guest-sys-net.log | tail -6 | cut -c1-200

sec "dom0 sshd logins on 127.0.0.1 since 23:24 UTC (mux sessions)"
journalctl -b 0 --no-pager -o short-iso -u sshd --since "2026-12-12 23:24:00 UTC" | grep -E 'Accepted|Connection closed|Disconnected|Timeout|error' | cut -c1-160 | tail -30
echo "sshd-session processes now: $(pgrep -c -f 'sshd-session')"

sec "inside sys-net: uplink unit, NIC, offloads, forwarding, nft"
qvm-run -p --no-gui -u root sys-net 'bash -s' <<'VMEOF' 2>&1
export LC_ALL=C
systemctl status qubes-network-uplink@eth0 --no-pager -l 2>&1 | head -12
journalctl -b --no-pager -o short-iso -u qubes-network-uplink@eth0 | tail -8
ethtool -i eth0 2>&1 | grep -E '^(driver|bus-info)'
ethtool -k eth0 2>&1 | grep -E '^(scatter-gather|tcp-segmentation-offload|generic-segmentation-offload|generic-receive-offload|tx-checksumming|rx-checksumming):'
ip -d link show vif7.0 2>&1 | head -2
echo "ip_forward: $(sysctl -n net.ipv4.ip_forward)"
for t in tcpdump conntrack ethtool nft; do command -v $t >/dev/null && echo "have $t" || echo "no $t"; done
nft list chain ip qubes postrouting 2>&1 | head -20
nft list chain ip qubes forward 2>&1 | head -30
VMEOF

sec "packet trace: sys-firewall connects to deb.debian.org (151.101.22.132:443); capture in sys-net on all interfaces"
qvm-run -p --no-gui -u root sys-net 'timeout 30 tcpdump -nni any -c 24 "tcp port 443 and host 151.101.22.132" 2>&1' > /tmp/ops-lab-reboot-tcpdump.txt 2>&1 &
tpid=$!
sleep 6
qvm-run -p --no-gui -u root sys-firewall 'curl -4 -sS -o /dev/null --max-time 12 --resolve deb.debian.org:443:151.101.22.132 -w "sys-firewall curl: http=%{http_code} time=%{time_total}s\n" https://deb.debian.org/; echo "curl rc=$?"' 2>&1
wait $tpid
cat /tmp/ops-lab-reboot-tcpdump.txt
rm -f /tmp/ops-lab-reboot-tcpdump.txt
