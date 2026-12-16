#!/bin/bash
set -u
cd /root/e2e/rv3cal
rm -f all.done
echo "$(date -u +%FT%TZ) RESUBMIT-V3-core-agent-linux NOTE START: second run, throwaway qubes e2e-rv3cal-* (templates cloned from fedora-44-xfce and debian-13-xfce with test builds of qubes-core-agent for PR 704); no dom0 package change (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
bash mktpl.sh fedora e2e-rv3cal-t704 rpm-rv3-704 > tpl-t704.log 2>&1
bash mktpl.sh fedora e2e-rv3cal-t704ctl rpm-rv3-704-ctl > tpl-t704ctl.log 2>&1
bash mktpl.sh debian e2e-rv3cal-d704 firewall.py.patched > tpl-d704.log 2>&1
bash mktpl.sh debian e2e-rv3cal-d704ctl firewall.py.reverted > tpl-d704ctl.log 2>&1
for arm in "fedora-stock fedora-44-xfce 1c7f00bc" "fedora-patched e2e-rv3cal-t704 82a5ba45" "fedora-reverted e2e-rv3cal-t704ctl 8697c1a0" \
           "debian-stock debian-13-xfce 1c7f00bc" "debian-patched e2e-rv3cal-d704 82a5ba45" "debian-reverted e2e-rv3cal-d704ctl 8697c1a0"; do
    set -- $arm
    bash rv3-704.sh $1 $2 $3 > run-$1.log 2>&1
done
qvm-prefs e2e-rv3cal-cl netvm '' 2>/dev/null
for vm in e2e-rv3cal-cl e2e-rv3cal-fw e2e-rv3cal-up e2e-rv3cal-t704 e2e-rv3cal-t704ctl e2e-rv3cal-d704 e2e-rv3cal-d704ctl; do qvm-kill $vm >/dev/null 2>&1; done
for vm in e2e-rv3cal-cl e2e-rv3cal-fw e2e-rv3cal-up e2e-rv3cal-t704 e2e-rv3cal-t704ctl e2e-rv3cal-d704 e2e-rv3cal-d704ctl; do qvm-remove -f $vm >/dev/null 2>&1; done
qvm-ls --raw-list | grep -c '^e2e-rv3cal' > cleanup.count
echo "$(date -u +%FT%TZ) RESUBMIT-V3-core-agent-linux NOTE END: removed the throwaway qubes e2e-rv3cal-* ($(cat cleanup.count) left) (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
echo ALL-DONE > all.done
