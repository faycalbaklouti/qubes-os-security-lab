#!/bin/bash
# EXP-U23 finding 04 in the lab: three-arm tag check on stock 4.3.53, with the fix (4.3.53 form: one prefix
# added to the existing created-by- check), regression, and reverted back to stock (re-proving the bug).
# Run as root in the lab u23 dom0.
set -u
D=/root/completion-20261212/EXP-U23
cd $D || exit 1
mkdir -p f04
exec > >(tee -a f04/arms.log) 2>&1
EXT=/usr/lib/python3.13/site-packages/qubes/ext/admin.py
wait_qubesd() { for i in $(seq 60); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; return 1; }
echo "=== f04 arms start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)"
sha256sum $EXT f04/admin.py.patched
diff -u $EXT f04/admin.py.patched
echo "e2e-u23-rip tags before: $(qvm-tags e2e-u23-rip list | tr '\n' ' ')"
echo "##### ARM 1: stock"
bash tagcheck.sh stock
echo "##### ARM 2: fix"
cp -p $EXT f04/admin.py.stock
cp f04/admin.py.patched $EXT; rm -f /usr/lib/python3.13/site-packages/qubes/ext/__pycache__/admin*.pyc
systemctl restart qubesd; wait_qubesd && echo qubesd-up; sha256sum $EXT
bash tagcheck.sh patched
echo "##### regression with the fix: normal GUI-domain calls and dom0's own use of the tags"
qvm-start --skip-if-running sys-gui
qvm-run -p sys-gui 'printf us | qrexec-client-vm sys-gui admin.vm.feature.Set+keyboard-layout | od -An -c | head -1; qrexec-client-vm dom0 admin.vm.List </dev/null | tr "\0" "\n" | grep -c "class="; qrexec-client-vm e2e-u23-in1 admin.vm.tag.Set+u23-probe </dev/null | od -An -c | head -1; qrexec-client-vm e2e-u23-in1 admin.vm.tag.Remove+u23-probe </dev/null | od -An -c | head -1' </dev/null
qvm-features sys-gui keyboard-layout; qvm-features -D sys-gui keyboard-layout
qvm-tags e2e-u23-in1 add backup-restore-in-progress && qvm-tags e2e-u23-in1 del backup-restore-in-progress && echo "dom0 qvm-tags add/del backup-restore-in-progress: ok"
qvm-shutdown --wait sys-gui
echo "##### ARM 3: reverted back to stock"
cp f04/admin.py.stock $EXT; rm -f /usr/lib/python3.13/site-packages/qubes/ext/__pycache__/admin*.pyc
systemctl restart qubesd; wait_qubesd && echo qubesd-up; sha256sum $EXT
rpm -V qubes-core-dom0 | grep -E 'ext/admin' || echo "rpm -V: qubes/ext/admin.py matches the package"
bash tagcheck.sh stock-reverted
echo "=== f04 arms end $(date -u +%FT%TZ)"
