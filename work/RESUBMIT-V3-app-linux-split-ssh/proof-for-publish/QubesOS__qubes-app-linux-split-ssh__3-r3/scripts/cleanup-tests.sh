#!/bin/bash
# Remove what an interrupted qubes.tests run leaves behind (test-inst qubes, qubes-test.xml, the test policy).
systemctl is-active qubesd >/dev/null || systemctl start qubesd
for d in $(xl list | awk '$1 ~ /^test-inst-/ {print $1}'); do xl destroy "$d"; done
rm -f /var/lib/qubes/qubes-test.xml /etc/qubes/policy.d/10-test.policy
for lv in $(lvs --noheadings -o lv_name qubes_dom0 | awk '$1 ~ /^vm-test-inst-/'); do lvremove -f "qubes_dom0/$lv" >/dev/null; done
rm -rf /var/lib/qubes/appvms/test-inst-*
for i in $(seq 60); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 3; done
