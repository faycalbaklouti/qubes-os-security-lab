#!/bin/bash
# Throwaway qubes for rv3idd-run.sh (root in dom0). The child is created BY the management qube
# through the Admin API, so qubesd itself gives it the created-by-e2e-rv3idd-mgmt tag.
set -u
P=e2e-rv3idd
exec > >(tee /root/e2e/RV3IDD/setup.log) 2>&1
echo "=== setup $(date -u +%FT%TZ)"
for q in mgmt victim shot; do
    qvm-create -q --class AppVM --template fedora-44-xfce --label purple $P-$q
    qvm-prefs $P-$q netvm ''
done
qvm-create -q --class StandaloneVM --label red --property virt_mode=hvm --property kernel='' \
    --property memory=400 --property maxmem=400 $P-hvm
qvm-prefs $P-hvm netvm ''
qvm-tags $P-shot add win-idd-testbed
qvm-tags $P-hvm add win-idd-testbed
echo "admin.vm.Create.AppVM * $P-mgmt dom0 allow target=dom0" > /etc/qubes/policy.d/29-e2e-rv3idd.policy
qvm-start -q $P-mgmt
printf 'name=%s label=red' $P-child | qvm-run -q -u root --pass-io $P-mgmt \
    "qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce; echo \" rc=\$?\"" 2>&1 | tr -d '\0'; echo
rm -f /etc/qubes/policy.d/29-e2e-rv3idd.policy
qvm-prefs $P-child netvm ''
for q in mgmt victim child shot hvm; do echo "$P-$q: class=$(qvm-prefs $P-$q klass) tags: $(qvm-tags $P-$q list | tr '\n' ' ')"; done
