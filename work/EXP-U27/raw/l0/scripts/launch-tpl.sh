
L=/root/completion-20261212/EXP-U27
cat > $L/scripts/tpl-update.sh <<'EOF1'
#!/bin/bash
L=/root/completion-20261212/EXP-U27
exec >> $L/tpl-update.log 2>&1
echo "=== $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
qvm-clone fedora-44-xfce e2e-u27-f44 || exit 1
qvm-prefs e2e-u27-f44 qrexec_timeout 600
qvm-start e2e-u27-f44
qvm-run -p -u root e2e-u27-f44 'grep -h "^\[" /etc/yum.repos.d/qubes-r4.repo; dnf -y --refresh --enablerepo=qubes-vm-r4.3-security-testing upgrade 2>&1 | tail -15; dnf -y install tcpdump wireguard-tools conntrack-tools nmap-ncat bind-utils 2>&1 | tail -5; rpm -q qubes-core-agent qubes-core-agent-networking nftables NetworkManager tcpdump wireguard-tools conntrack-tools systemd python3' </dev/null
qvm-shutdown --wait e2e-u27-f44
echo "F44_DONE $(date -u +%FT%TZ)"

EOF1
cat > $L/scripts/whonix-update.sh <<'EOF2'
#!/bin/bash
L=/root/completion-20261212/EXP-U27
exec >> $L/whonix-update.log 2>&1
echo "=== $(date -u +%FT%TZ)"
for t in whonix-gateway-18 whonix-workstation-18; do
  qvm-prefs $t qrexec_timeout 600
  qvm-start $t
  qvm-run -p -u root $t 'f=/etc/apt/sources.list.d/qubes-r4.list; grep -n securitytesting $f; sed -i "s/^#\s*\(deb .*securitytesting.*\)/\1/" $f; grep -n securitytesting $f; apt-get update 2>&1 | tail -4; DEBIAN_FRONTEND=noninteractive apt-get -y -o Dpkg::Options::=--force-confold dist-upgrade 2>&1 | tail -8; dpkg -l qubes-core-agent qubes-core-agent-networking qubes-whonix whonix-firewall helper-scripts sdwdate 2>&1 | tail -7' </dev/null
  qvm-shutdown --wait $t
  echo "$t DONE $(date -u +%FT%TZ)"
done
echo WHONIX_DONE

EOF2
chmod +x $L/scripts/*.sh
setsid nohup $L/scripts/tpl-update.sh </dev/null >/dev/null 2>&1 &
setsid nohup $L/scripts/whonix-update.sh </dev/null >/dev/null 2>&1 &
sleep 5; tail -3 $L/tpl-update.log $L/whonix-update.log
