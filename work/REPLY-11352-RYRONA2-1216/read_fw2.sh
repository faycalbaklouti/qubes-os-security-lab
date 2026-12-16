
cd /srv/qubes-lab/repos/qubes-core-agent-linux
M=573c5c057134b6966c2d507e671d7f55dfbd5e1b
T=e1cf5585c03149ec9e331983515b0431779f2da0
git cat-file -t $T
for f in vm-systemd/qubes-firewall.service vm-systemd/qubes-network.service vm-systemd/network-proxy-setup.sh vm-systemd/network-proxy-stop.sh qubesagent/firewall.py network/qubes-ipv4.nft network/qubes-ipv6.nft; do
  echo "$(git rev-parse $T:$f) $(git rev-parse $M:$f) $f"
done
git describe --tags $T 2>/dev/null; git tag --contains $T | head -3
echo "===== firewall.py 580-640"; git show $M:qubesagent/firewall.py | cat -n | sed -n '575,640p'
