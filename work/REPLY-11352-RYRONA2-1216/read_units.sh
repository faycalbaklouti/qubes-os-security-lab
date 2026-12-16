
set -u
cd /srv/qubes-lab/repos/qubes-core-agent-linux
M=573c5c057134b6966c2d507e671d7f55dfbd5e1b
for f in vm-systemd/qubes-firewall.service vm-systemd/qubes-network.service vm-systemd/network-proxy-setup.sh vm-systemd/network-proxy-stop.sh; do
  echo "===== $f"; git show $M:$f | cat -n
done
echo "===== grep ordering/requirement refs to the two units at main"
git grep -n -e 'qubes-network' -e 'qubes-firewall' $M -- '*.service' '*.target' '*.socket' '*.path' '*.timer' '*.conf' '*.preset' 2>/dev/null | sed "s/^$M://" | head -60
echo "===== grep ip_forward / forwarding at main"
git grep -n -e 'ip_forward' -e 'forwarding' $M -- . 2>/dev/null | sed "s/^$M://" | grep -v -e '^debian/changelog' -e 'rpm_spec/.*changelog' | head -60
echo "===== diff v4.3.48..main on these files"
git diff --stat e1cf5585c03149ec9e331983515b0431779f2da0 $M -- vm-systemd/qubes-firewall.service vm-systemd/qubes-network.service vm-systemd/network-proxy-setup.sh vm-systemd/network-proxy-stop.sh qubesagent/firewall.py network/qubes-ipv4.nft network/qubes-ipv6.nft
git log --oneline -3 $M
