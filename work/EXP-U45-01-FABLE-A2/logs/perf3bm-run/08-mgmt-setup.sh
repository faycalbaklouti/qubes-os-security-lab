#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
exec > "$d/logs/mgmt-setup.log" 2>&1
set -x
inc=/etc/qubes/policy.d/include
mkdir -p "$d/policy-backup"
cp -a "$inc/admin-local-rwx" "$inc/admin-global-ro" "$inc/admin-local-ro" "$d/policy-backup/"
printf '%s\n' "$MG @tag:created-by-$MG allow target=dom0" "$MG $MG allow target=dom0" >> "$inc/admin-local-rwx"
printf '%s\n' "$MG @adminvm allow target=dom0" "$MG @tag:created-by-$MG allow target=dom0" "$MG $MG allow target=dom0" "$MG $T allow target=dom0" >> "$inc/admin-global-ro"
printf '%s\n' "$MG $T allow target=dom0" >> "$inc/admin-local-ro"
cat > "$MGPOL" <<EOF
admin.vm.Create.DispVM           +$DVM $MG dom0 allow
admin.vm.property.Get            +label $MG $DVM allow target=dom0
ansible.CreateManagementPolicies * $MG @tag:created-by-$MG allow target=dom0
ansible.RemoveManagementPolicies * $MG @tag:created-by-$MG allow target=dom0
qubes.AnsibleVM                  * $MG @tag:created-by-$MG allow
qubes.Filecopy                   * $MG @tag:created-by-$MG allow
admin.vm.property.Get            * $MG dom0 allow
EOF
if ! python3 -c 'from qrexec.policy.parser import FilePolicy; FilePolicy(); print("policy parses")'; then
    cp -a "$d/policy-backup/admin-local-rwx" "$d/policy-backup/admin-global-ro" "$d/policy-backup/admin-local-ro" "$inc/"
    rm -f "$MGPOL"
    echo "POLICY PARSE FAILED: include files restored, $MGPOL removed"
    exit 1
fi
qvm-create --class AppVM --template "$T" --label black "$MG"
qvm-prefs "$MG" netvm ''
qvm-create --class AppVM --template fedora-44-xfce --label red "$MT"
qvm-prefs "$MT" netvm ''
qvm-prefs "$MT" management_dispvm "$DVM"
qvm-tags "$MT" add "created-by-$MG"
qvm-start "$MG"
qvm-copy-to-vm "$MG" "$d"/rpms44/*.rpm "$d/play-mgmt/play.yml" "$d/play-mgmt/inventory"
qvm-run -p -u root --no-gui "$MG" 'ls -l /home/user/QubesIncoming/dom0/'
