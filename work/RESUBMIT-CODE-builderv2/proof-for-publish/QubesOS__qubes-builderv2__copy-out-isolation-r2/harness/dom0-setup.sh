#!/bin/sh
# Runs in dom0: the README's "Qubes executor" setup, builder qube work-qubesos.
set -e
S=work-qubesos
D=qubes-builder-dvm
T=fedora-44-xfce
echo "=== dom0 boot_id $(cat /proc/sys/kernel/random/boot_id); $(rpm -q qubes-core-dom0); $(date -u)"
for vm in sys-usb sys-whonix; do
    qvm-prefs "$vm" autostart False 2>/dev/null || true
    qvm-shutdown --wait --timeout 120 "$vm" 2>/dev/null || true
done
qvm-clone -q "$T" builder-tpl 2>/dev/null || true
qvm-prefs builder-tpl memory 1500
qvm-prefs builder-tpl maxmem 2500
qvm-prefs builder-tpl netvm sys-firewall
qvm-volume extend builder-tpl:root 30g
qvm-create -q --class AppVM --template builder-tpl --label red "$S" 2>/dev/null || true
qvm-create -q --class AppVM --template builder-tpl --label red "$D" 2>/dev/null || true
qvm-prefs "$S" memory 1500
qvm-prefs "$S" maxmem 3000
qvm-prefs "$D" memory 1500
qvm-prefs "$D" maxmem 3000
qvm-prefs "$D" template_for_dispvms True
qvm-prefs "$S" default_dispvm "$D"
qvm-volume extend "$S":private 30g
qvm-volume extend "$D":private 30g
cat > /etc/qubes/policy.d/50-qubesbuilder.policy <<EOF
admin.vm.CreateDisposable * ${S} dom0 allow target=dom0
admin.vm.CreateDisposable * ${S} ${D} allow target=dom0

admin.vm.CurrentState * ${S} @tag:disp-created-by-${S} allow target=dom0
admin.vm.List         * ${S} @tag:disp-created-by-${S} allow target=dom0
admin.vm.Start        * ${S} @tag:disp-created-by-${S} allow target=dom0
admin.vm.Kill         * ${S} @tag:disp-created-by-${S} allow target=dom0
admin.vm.Remove       * ${S} @tag:disp-created-by-${S} allow target=dom0

qubesbuilder.FileCopyIn  * ${S} @tag:disp-created-by-${S} allow
qubesbuilder.FileCopyOut * ${S} @tag:disp-created-by-${S} allow

qubes.Filecopy       * ${S} @tag:disp-created-by-${S} allow
qubes.WaitForSession * ${S} @tag:disp-created-by-${S} allow
qubes.VMShell        * ${S} @tag:disp-created-by-${S} allow
EOF
qvm-ls --raw-data --fields name,class,template,netvm | grep -E "^(builder-tpl|${S}|${D})\|"
echo setup-ok
