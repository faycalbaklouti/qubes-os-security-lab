#!/bin/bash
echo "--- qubesctl source"; sed -n 40,140p /usr/bin/qubesctl
echo "--- sys-net prefs"; for p in virt_mode qrexec_timeout memory maxmem; do echo "sys-net $p=$(qvm-prefs sys-net $p)"; done
echo "sys-firewall qrexec_timeout=$(qvm-prefs sys-firewall qrexec_timeout)"
echo "--- sg setting in sys-net"; timeout 60 qvm-run -p --no-gui -u root sys-net 'ethtool -k eth0 2>/dev/null | grep -E "^scatter-gather:"; ls /rw/config/rc.local.d/ 2>/dev/null'
echo "--- https from sys-firewall"; timeout 90 qvm-run -p --no-gui sys-firewall 'curl -sS -o /dev/null -w "%{http_code}\n" --max-time 40 https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml'; echo "rc=$?"
echo "--- dom0 update listing"; timeout 400 qubes-dom0-update --action=list dummy-psu-sender dummy-backlight-dom0 2>&1 | tail -8; echo "rc=${PIPESTATUS[0]}"
date -u +%FT%TZ
