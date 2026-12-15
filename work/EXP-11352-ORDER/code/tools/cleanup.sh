#!/bin/bash
cd /root/e2e/EXP-11352-ORDER
{
echo "cleanup (second attempt) start $(date -u +%FT%TZ) host boot_id $(cat /proc/sys/kernel/random/boot_id)"
pkill -f 'qrexec-client -d e2e-11352o-u[p] -p exec python3 -u /root/sniff[.]py'; sleep 1
for q in e2e-11352o-c1 e2e-11352o-fw e2e-11352o-fw2 e2e-11352o-dfw e2e-11352o-up e2e-11352o-dvm e2e-11352o-tpl; do
  if qvm-check --quiet --running $q 2>/dev/null; then timeout 120 qvm-shutdown --wait --force $q || timeout 60 qvm-kill $q; fi
done
for q in e2e-11352o-c1 e2e-11352o-dfw e2e-11352o-fw e2e-11352o-fw2 e2e-11352o-up e2e-11352o-dvm e2e-11352o-tpl; do
  if qvm-check --quiet $q 2>/dev/null; then qvm-remove -f $q && echo "removed $q" || echo "FAILED to remove $q"; fi
done
echo "qubes named e2e-11352o-* left: $(qvm-ls --raw-list | grep -c e2e-11352o)"
echo "dirs left: $(ls /var/lib/qubes/appvms /var/lib/qubes/vm-templates | grep -c 11352o)"
echo "processes left: $(pgrep -f 'e2e-11352[o]|stamp[.]py|sniff[.]py|chain2?[.]sh' | wc -l)"
echo "cleanup end $(date -u +%FT%TZ)"
} >> runs/cleanup.log 2>&1
tar czf /root/e2e/EXP-11352-ORDER-runs.tgz runs tools
ls -la /root/e2e/EXP-11352-ORDER-runs.tgz >> runs/cleanup.log
echo CLEANUP-DONE >> runs/cleanup.log
