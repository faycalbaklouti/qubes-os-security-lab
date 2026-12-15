#!/bin/bash
echo "--- lab fix: sg off on sys-net eth0 (nested lab network quirk, not a Qubes finding)"
timeout 60 qvm-run -p --no-gui -u root sys-net 'ethtool -K eth0 sg off; ethtool -k eth0 | grep -E "^scatter-gather:"'
echo "--- https from sys-firewall"; timeout 90 qvm-run -p --no-gui sys-firewall 'curl -sS -o /dev/null -w "%{http_code}\n" --max-time 40 https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml'; echo "rc=$?"
echo "--- running dom0 update processes"; pgrep -af "qubes-dom0-update|qubes-download-dom0" | cut -c1-200
ls -la /var/lib/qubes/updates/ 2>/dev/null | head; ls -la /var/lock/ 2>/dev/null | grep -i dom0
date -u +%FT%TZ
