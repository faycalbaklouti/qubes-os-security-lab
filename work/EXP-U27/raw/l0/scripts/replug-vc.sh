. /root/completion-20261212/EXP-U27/tools/lib.sh
qr e2e-u27-vpn "ls -la /var/log/xen/ 2>&1; tail -n 20 /var/log/xen/xldevd.log 2>/dev/null | cut -c1-200"
echo "== fwa vifs"; qr e2e-u27-fwa "ip -br a | grep vif"
echo "== replug vc"; qvm-prefs e2e-u27-vc netvm ''; sleep 3; qvm-prefs e2e-u27-vc netvm e2e-u27-vpn; sleep 15
qr e2e-u27-vpn "ip -br a | grep vif; tail -n 6 /var/log/xen/xldevd.log 2>/dev/null | cut -c1-200"
qr e2e-u27-vc 'ip -br a; ping -c 3 -W 2 198.51.100.77 | tail -2'
