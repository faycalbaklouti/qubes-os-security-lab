#!/bin/sh
# Rerun the management-qube arms after fixing a lab setup error: the dom0 arms
# ran ansible-playbook as root, so the proxy's direct call of the policy helper
# created /run/qubes/policy.d/30-qubes-ansible.policy as root:qubes 644, and the
# helper started over qrexec runs as user and could not append to it.
set -u
. /root/e2e/U45A2/env.sh
exec > "$d/logs/mgmt-retry-prep.log" 2>&1
set -x
pol=/run/qubes/policy.d/30-qubes-ansible.policy
stat -c '%U:%G %a %s %n' /run/qubes/policy.d "$pol"
runuser -u user -- python3 -c 'open("/run/qubes/policy.d/30-qubes-ansible.policy", "a+")' || echo "user cannot open the policy file for appending"
mv "$d/logs/mgmt-main.log" "$d/logs/mgmt-main.policy-file-root-owned.log"
mv "$d/logs/mgmt-fix.log" "$d/logs/mgmt-fix.policy-file-root-owned.log"
qvm-ls --raw-data --fields NAME,CLASS,STATE | grep -E '^disp-mgmt-e2e-u45a2-mt' || true
qvm-prefs disp-mgmt-e2e-u45a2-mt auto_cleanup
qvm-kill disp-mgmt-e2e-u45a2-mt || true
qvm-check disp-mgmt-e2e-u45a2-mt && qvm-remove --force disp-mgmt-e2e-u45a2-mt
qvm-check disp-mgmt-e2e-u45a2-mt || echo "disp-mgmt-e2e-u45a2-mt is gone"
[ -s "$pol" ] || rm -f "$pol"
ls -la /run/qubes/policy.d
swaplog "NOTE removed the empty root-owned $pol left by the root-run dom0 plays and the disposable disp-mgmt-e2e-u45a2-mt left by the failed main run; rerunning the management-qube arms"
set +x
sh "$d/08-mgmt-run.sh" main qubes-ansible-admin-1.4.3-1.fc44.main.noarch.rpm
echo "MGMT main RC=$?"
sh "$d/08-mgmt-run.sh" fix qubes-ansible-admin-1.4.3-1.fc44.fix.noarch.rpm
echo "MGMT fix RC=$?"
stat -c '%U:%G %a %s %n' "$pol"
qvm-ls --raw-data --fields NAME,CLASS,STATE | grep -E '^(disp-mgmt-|e2e-u45a2-)' || true
echo MGMT_RETRY_DONE
