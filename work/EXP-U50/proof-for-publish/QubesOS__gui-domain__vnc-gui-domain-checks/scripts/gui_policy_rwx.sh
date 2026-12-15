#!/bin/bash
set -eu
B=/root/e2e/EXP-U50/gui
INC=/etc/qubes/policy.d/include/e2e-exp-u50-gui-local-rwx
POL=$B/29-e2e-exp-u50-gui.policy
printf '%s\n' 'e2e-exp-u50-gui @tag:guivm-e2e-exp-u50-gui allow target=dom0' 'e2e-exp-u50-gui e2e-exp-u50-gui allow target=dom0' > $B/inc-rwx
cp $B/29-e2e-exp-u50-gui.policy.base $POL
echo '## Same rights as the Salt state appending the GUI domain to include/admin-local-rwx, scoped to this file.' >> $POL
awk '$1=="!include-service" && $4=="include/admin-local-rwx" {print "!include-service", $2, $3, "include/e2e-exp-u50-gui-local-rwx"}' \
    /etc/qubes/policy.d/90-admin-default.policy >> $POL
grep -c 'e2e-exp-u50-gui-local-rwx' $POL
install -m 664 -g qubes $B/inc-rwx $INC
qubes-policy-lint $POL && install -m 664 $POL /etc/qubes/policy.d/29-e2e-exp-u50-gui.policy
qrexec-policy-exec --just-evaluate e2e-exp-u50-gui e2e-exp-u50-gui admin.vm.property.Set+keyboard_layout; echo "self property.Set rc=$?"
qrexec-policy-exec --just-evaluate e2e-exp-u50-gui e2e-exp-u50-att admin.vm.feature.CheckWithTemplate+gui; echo "att CheckWithTemplate rc=$?"
qrexec-policy-exec --just-evaluate e2e-exp-u50-gui dom0 admin.vm.property.Set+default_netvm; echo "dom0 property.Set (must be denied) rc=$?"
