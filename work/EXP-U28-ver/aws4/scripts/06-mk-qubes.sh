#!/bin/bash
echo "== dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
sed -n 12,24p /etc/qubes/policy.d/90-default.policy
for q in mytcp-service mytcp-service-bis; do
  qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label orange --prop netvm= --prop memory=600 --prop maxmem=0 --prop qrexec_timeout=600 $q
  echo "create $q rc=$?"
done
qvm-prefs untrusted memory 800; qvm-prefs untrusted maxmem 0; qvm-prefs untrusted qrexec_timeout 600
qvm-ls --raw-data --fields name,class,template,netvm,memory,maxmem mytcp-service mytcp-service-bis untrusted
qvm-tags untrusted list; qvm-tags mytcp-service list
