#!/bin/bash
# EXP-U23: protected-tag paths the fuzzer did not reach, called from sys-gui (policy of qvm.sys-gui, 'ro').
# Run as root in the lab u23 dom0 (private nested Qubes OS 4.3.2 lab on aws3; KSM on at L0).
set -u
D=/root/completion-20261212/EXP-U23
exec > >(tee -a $D/f04/tagcheck-${1:-run}.log) 2>&1
echo "=== tagcheck start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)"
rpm -q qubes-core-dom0
qvm-start --skip-if-running sys-gui
c() {  # c TARGET SERVICE PAYLOAD
  echo "+ from sys-gui: qrexec-client-vm $1 $2  (payload: '$3')"
  qvm-run -p sys-gui "printf %s '$3' | qrexec-client-vm $1 $2 2>&1 | tr '\0' ' ' | head -c 300; echo" </dev/null
}
echo "--- protected by qubes/ext/admin.py in 4.3.53 (expected: refused)"
c e2e-u23-in1 admin.vm.tag.Set+created-by-dom0 ''
c e2e-u23-in1 admin.vm.feature.Set+preload-dispvm '1'
echo "--- backup-restore-* tags are not protected in 4.3.53 or main: sys-gui tags itself"
echo "sys-gui tags before: $(qvm-tags sys-gui list | tr '\n' ' ')"
c sys-gui admin.vm.tag.Set+backup-restore-mgmt ''
echo "sys-gui tags after:  $(qvm-tags sys-gui list | tr '\n' ' ')"
echo "--- with that tag, the 85-admin-backup-restore policy now applies to sys-gui"
c dom0 admin.vm.Create.AppVM+fedora-44-xfce 'name=e2e-u23-gc label=red'
qvm-ls --raw-data -O NAME,CLASS,GUIVM,TAGS e2e-u23-gc 2>&1
echo "admin.vm.List on dom0 now lists vault: $(qvm-run -p sys-gui 'qrexec-client-vm dom0 admin.vm.List </dev/null | tr "\0" "\n" | grep -c "^vault "' </dev/null)"
echo "e2e-u23-rip (tagged backup-restore-in-progress, outside sys-gui scope) label before: $(qvm-prefs e2e-u23-rip label)"
c e2e-u23-rip admin.vm.property.Set+label 'blue'
echo "e2e-u23-rip label after: $(qvm-prefs e2e-u23-rip label)"
echo "--- cleanup"
qvm-check -q e2e-u23-gc 2>/dev/null && qvm-remove -f e2e-u23-gc
qvm-tags sys-gui del backup-restore-mgmt
qvm-prefs e2e-u23-rip label gray
echo "sys-gui tags: $(qvm-tags sys-gui list | tr '\n' ' ')  rip label: $(qvm-prefs e2e-u23-rip label)  gc exists: $(qvm-check -q e2e-u23-gc 2>/dev/null && echo yes || echo no)"
qvm-shutdown --wait sys-gui
echo "=== tagcheck end $(date -u +%FT%TZ)"
