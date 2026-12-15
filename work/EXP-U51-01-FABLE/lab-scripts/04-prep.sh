#!/bin/bash
set -u
echo "=== prep $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) ==="
for f in 10-lab-updates.policy 30-qrx-smoke.policy 50-config-updates.policy; do echo "--- $f"; cat /etc/qubes/policy.d/$f; done
echo "--- shutting down sys-usb and removing leftover test qubes of the base image"
qvm-shutdown --wait --timeout 120 sys-usb; echo "sys-usb shutdown rc=$?"
for q in j2-pdf l1b-cl l1b-fw qdb-test qrx-dst qrx-src; do qvm-remove -f $q; echo "remove $q rc=$?"; done
rm -f /etc/qubes/policy.d/30-qrx-smoke.policy
echo "--- disabling the installer's state tops (as the installer does after a completed initial setup)"
qubesctl top.disable qvm.anon-whonix qvm.default-dispvm qvm.personal qvm.sys-firewall qvm.sys-net qvm.sys-usb qvm.sys-whonix qvm.untrusted qvm.vault qvm.work 2>&1 | tail -15
ls -la /srv/salt/_tops/base/ /srv/pillar/_tops/base/
mkdir -p /root/u51f/orig
cp -a /srv/pillar/base/qvm/sys-gui.sls /root/u51f/orig/
cp -a /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro /etc/qubes/policy.d/include/admin-local-rwx /root/u51f/orig/
ls -la /root/u51f/orig/
echo "--- qubesctl colour options"
qubesctl --help 2>&1 | head -40
echo "--- test.ping forms"
qubesctl --no-color test.ping; echo "rc=$?"
echo "--- qvm-ls"; qvm-ls --fields name,state,class,template,netvm 2>&1 | grep -v "please wait"
xl info | grep free_memory; cat /proc/loadavg
echo "=== prep done ==="
