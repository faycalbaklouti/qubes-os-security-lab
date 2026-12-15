#!/bin/bash
echo "== lab network fix (lab-only, not a finding): dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
qvm-prefs sys-net virt_mode
timeout 120 qvm-run -p --no-gui -u root sys-net 'ethtool -k eth0 | grep -E "scatter-gather:|tx-scatter"; ethtool -i eth0 | head -2; ethtool -K eth0 sg off; ethtool -k eth0 | grep -E "^scatter-gather:"; mkdir -p /rw/config/rc.local.d; printf "#!/bin/sh\nethtool -K eth0 sg off\n" > /rw/config/rc.local.d/lab-e1000e-sg-off.rc; chmod +x /rw/config/rc.local.d/lab-e1000e-sg-off.rc; ls -la /rw/config/rc.local.d/' 2>&1 </dev/null
echo "--- from sys-firewall:"
timeout 150 qvm-run -p --no-gui sys-firewall 'for u in https://www.qubes-os.org/ https://yum.qubes-os.org/r4.3/current/dom0/fc41/repodata/repomd.xml https://mirrors.fedoraproject.org/metalink?repo=fedora-41\&arch=x86_64; do curl -s -o /dev/null -m 40 -w "%{http_code} %{time_total}s $u\n" "$u"; done' 2>&1 </dev/null
echo "[rc=$?]"
