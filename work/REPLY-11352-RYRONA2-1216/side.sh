
cd /srv/qubes-lab/repos/qubes-core-agent-linux
M=573c5c057134b6966c2d507e671d7f55dfbd5e1b
echo "===== vif-qubes-nat.sh"; git show $M:network/vif-qubes-nat.sh | cat -n | sed -n '1,110p'
echo "===== packaging: restart/try-restart of qubes-firewall or qubes-network"
git grep -n -e 'qubes-firewall' -e 'qubes-network' $M -- rpm_spec debian archlinux 2>/dev/null | sed "s/^$M://" | grep -v -i changelog | head -40
git grep -n -e 'systemd_postun_with_restart' -e 'try-restart' -e 'restart' $M -- rpm_spec/core-agent.spec.in 2>/dev/null | sed "s/^$M://" | head -20
