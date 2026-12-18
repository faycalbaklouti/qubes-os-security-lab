#!/bin/bash
# cleanup.sh: remove every qube, policy file and dom0 change of this lane
. /root/e2e/REV-SPLITSSH3-DEMI-20261218/scripts/lib.sh
{
hdr cleanup
systemctl is-active qubesd >/dev/null || systemctl start qubesd
waitq
for q in e2e-rvss-vault-f e2e-rvss-client-f e2e-rvss-vault-d e2e-rvss-client-d $NETQ $TF $TD; do
  qvm-check -q $q 2>/dev/null || continue
  qvm-check -q --running $q 2>/dev/null && timeout 300 qvm-shutdown --wait $q
  qvm-remove -f $q && echo "removed $q"
done
rm -f $POL /var/lib/qubes/qubes-class-test.xml; rm -rf /run/e2e-rvss
rpm -q qubes-split-ssh-dom0 >/dev/null 2>&1 && rpm -e qubes-split-ssh-dom0
echo "dom0 package: $(rpm -q qubes-split-ssh-dom0)"
echo "lane qubes left: $(qvm-ls --raw-list | grep -c -E '^(e2e-rvss|test-inst)')"
echo "lane volumes left: $(lvs --noheadings -o lv_name qubes_dom0 | grep -c -E 'e2e-rvss|test-inst')"
echo "policy files of the lane: $(ls /etc/qubes/policy.d/ | grep -c rvss)"
echo "rpm -V qubes-core-dom0: $(rpm -V qubes-core-dom0 | grep -v '/var/run/qubes' | wc -l) unexpected lines"
echo "thin pool: $(lvs --noheadings -o data_percent qubes_dom0/vm-pool | tr -d ' ')% used"
hdr "cleanup done"
} 2>&1 | tee $W/logs/cleanup.log
