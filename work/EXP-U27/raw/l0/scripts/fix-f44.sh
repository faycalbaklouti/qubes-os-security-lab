
L=/root/completion-20261212/EXP-U27
ls -la /var/lib/qubes/vm-kernels/6.18.66-2.fc41/ /var/lib/qubes/vm-kernels/6.18.64-1.fc41/
qvm-prefs e2e-u27-f44 kernel; qvm-prefs whonix-gateway-18 kernel; qvm-prefs sys-whonix kernel
virsh -c xen:/// dumpxml e2e-u27-f44 2>/dev/null | grep -A3 "<disk" | grep -E "source|target" | head -12
pkill -f 'scripts/tpl-update.sh'; sleep 1
qvm-kill e2e-u27-f44; sleep 3; qvm-check --running e2e-u27-f44 2>&1
cat > $L/scripts/tpl-update2.sh <<'EOF'
#!/bin/bash
L=/root/completion-20261212/EXP-U27
exec >> $L/tpl-update.log 2>&1
echo "=== retry $(date -u +%FT%TZ) kernel=$(qvm-prefs e2e-u27-f44 kernel)"
qvm-start e2e-u27-f44 && echo STARTED
qvm-run -p -u root e2e-u27-f44 'grep -h "^\[" /etc/yum.repos.d/qubes-r4.repo; dnf -y --refresh --enablerepo=qubes-vm-r4.3-security-testing upgrade 2>&1 | tail -15; dnf -y install tcpdump wireguard-tools conntrack-tools nmap-ncat bind-utils 2>&1 | tail -5; rpm -q qubes-core-agent qubes-core-agent-networking nftables NetworkManager tcpdump wireguard-tools conntrack-tools systemd python3' </dev/null
qvm-shutdown --wait e2e-u27-f44
echo "F44_DONE $(date -u +%FT%TZ)"
EOF
chmod +x $L/scripts/tpl-update2.sh
setsid nohup $L/scripts/tpl-update2.sh </dev/null >/dev/null 2>&1 &
sleep 2; tail -n 2 $L/tpl-update.log
