#!/bin/sh
# JQ21-U13: throwaway builder pair for builderv2 copy_out regression (aws4 lab dom0)
set -e
S=e2e-jq21-builder; D=e2e-jq21-bdvm
qvm-create -q --class AppVM --template fedora-44-xfce --label red $S || true
qvm-create -q --class AppVM --template fedora-44-xfce --label red $D || true
qvm-prefs $D template_for_dispvms True
qvm-prefs $D netvm ''
cat > /etc/qubes/policy.d/29-e2e-jq21.policy <<P
admin.vm.CreateDisposable * $S $D allow target=dom0
admin.vm.CreateDisposable * $S dom0 allow target=dom0
admin.vm.CurrentState * $S @tag:disp-created-by-$S allow target=dom0
admin.vm.List         * $S @tag:disp-created-by-$S allow target=dom0
admin.vm.Start        * $S @tag:disp-created-by-$S allow target=dom0
admin.vm.Kill         * $S @tag:disp-created-by-$S allow target=dom0
admin.vm.Remove       * $S @tag:disp-created-by-$S allow target=dom0
qubesbuilder.FileCopyIn  * $S @tag:disp-created-by-$S allow
qubesbuilder.FileCopyOut * $S @tag:disp-created-by-$S allow
qubes.Filecopy       * $S @tag:disp-created-by-$S allow
qubes.WaitForSession * $S @tag:disp-created-by-$S allow
qubes.VMShell        * $S @tag:disp-created-by-$S allow
P
qvm-start --skip-if-running $S
echo setup-ok
