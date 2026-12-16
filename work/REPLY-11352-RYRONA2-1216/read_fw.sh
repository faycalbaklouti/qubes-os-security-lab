
cd /srv/qubes-lab/repos/qubes-core-agent-linux
M=573c5c057134b6966c2d507e671d7f55dfbd5e1b
echo "===== firewall.py 330-410"; git show $M:qubesagent/firewall.py | cat -n | sed -n '330,410p'
echo "===== firewall.py 640-700"; git show $M:qubesagent/firewall.py | cat -n | sed -n '640,700p'
echo "===== qubes-ipv4.nft 1-40"; git show $M:network/qubes-ipv4.nft | cat -n | sed -n '1,40p'
echo "===== qubes-ipv6.nft 20-40"; git show $M:network/qubes-ipv6.nft | cat -n | sed -n '20,40p'
