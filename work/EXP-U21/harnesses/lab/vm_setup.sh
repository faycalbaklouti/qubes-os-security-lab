#!/bin/bash
# dom0: patched template clone + two qube pairs (patched a/b, stock sa/sb) for the qube-side checks.
set -eu
D=/root/completion-20261212/EXP-U21
LOG=$D/vm-setup.log
exec > >(tee "$LOG") 2>&1
echo "== vm setup host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
qvm-check -q e2e-u21-tpl 2>/dev/null || qvm-clone fedora-44-xfce e2e-u21-tpl
qvm-start --skip-if-running e2e-u21-tpl
for r in "$D"/rpms/vm/*.rpm; do qvm-run --pass-io -u root e2e-u21-tpl "cat > /tmp/$(basename "$r")" < "$r"; done
qvm-run --pass-io -u root e2e-u21-tpl 'echo "before:"; rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm; rpm -Fvh /tmp/*.fc44u21k1.x86_64.rpm; echo "after:"; rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm; sha256sum /usr/lib64/libqrexec-utils.so.* /usr/bin/qrexec-client-vm'
qvm-shutdown --wait e2e-u21-tpl
for pair in "e2e-u21-a e2e-u21-tpl" "e2e-u21-b e2e-u21-tpl" "e2e-u21-sa fedora-44-xfce" "e2e-u21-sb fedora-44-xfce"; do
  set -- $pair
  qvm-check -q "$1" 2>/dev/null || qvm-create --class AppVM --template "$2" --label red "$1"
  qvm-prefs "$1" netvm ''; qvm-prefs "$1" memory 500; qvm-prefs "$1" maxmem 500; qvm-prefs "$1" vcpus 1
done
cat > /etc/qubes/policy.d/10-u21-vm.policy <<'EOF'
qubes.Filecopy * e2e-u21-a e2e-u21-b allow
qubes.Filecopy * e2e-u21-sa e2e-u21-sb allow
u21.Zero * e2e-u21-a e2e-u21-b allow
u21.Zero * e2e-u21-sa e2e-u21-sb allow
EOF
echo "== setup done $(date -u +%FT%TZ)"
