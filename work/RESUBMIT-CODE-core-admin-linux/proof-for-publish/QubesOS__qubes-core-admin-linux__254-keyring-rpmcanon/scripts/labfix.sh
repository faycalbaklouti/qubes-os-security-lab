#!/bin/bash
# RESUBMIT-CODE-core-admin-linux: lab-only settings for the private nested lab rcal254 (from /srv/e2e/README.md "Lab fixes"; not Qubes findings)
echo "=== lab fixes $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
for q in sys-usb sys-whonix; do qvm-prefs "$q" autostart False; qvm-shutdown --wait --timeout 120 "$q" 2>/dev/null; done
for q in sys-net sys-firewall; do qvm-prefs "$q" qrexec_timeout 600; done
qvm-start --skip-if-running sys-net
qvm-run -q -u root sys-net 'mkdir -p /rw/config/rc.local.d && echo "ethtool -K eth0 sg off" > /rw/config/rc.local.d/lab-e1000e-sg-off.rc && ethtool -K eth0 sg off && ethtool -k eth0 | grep scatter-gather:'
qvm-start --skip-if-running sys-firewall
qvm-ls --running --raw-data --fields name,state,class
qvm-run -q -p sys-firewall 'curl -sS -o /dev/null -w "https from sys-firewall: %{http_code}\n" https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml' 2>&1
echo "updatevm template chain: $(qvm-prefs sys-firewall template) -> $(qvm-prefs "$(qvm-prefs sys-firewall template)" template); agent $(qvm-features fedora-44-xfce qubes-agent-version 2>&1)"
