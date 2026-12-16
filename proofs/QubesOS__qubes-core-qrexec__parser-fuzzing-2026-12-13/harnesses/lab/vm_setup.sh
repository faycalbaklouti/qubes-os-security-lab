#!/bin/bash
# dom0: patched template clone + two qube pairs (patched a/b, stock sa/sb) for the qube-side checks.
set -eu
D=/srv/audit/qrexec-fuzz
LOG=$D/vm-setup.log
exec > >(tee "$LOG") 2>&1
echo "== vm setup host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
qvm-check -q test-template 2>/dev/null || qvm-clone fedora-44-xfce test-template
qvm-start --skip-if-running test-template
for r in "$D"/rpms/vm/*.rpm; do qvm-run --pass-io -u root test-template "cat > /tmp/$(basename "$r")" < "$r"; done
qvm-run --pass-io -u root test-template 'echo "before:"; rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm; rpm -Fvh /tmp/*.fc44u21k1.x86_64.rpm; echo "after:"; rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm; sha256sum /usr/lib64/libqrexec-utils.so.* /usr/bin/qrexec-client-vm'
qvm-shutdown --wait test-template
for pair in "patched-a test-template" "patched-b test-template" "stock-a fedora-44-xfce" "stock-b fedora-44-xfce"; do
  set -- $pair
  qvm-check -q "$1" 2>/dev/null || qvm-create --class AppVM --template "$2" --label red "$1"
  qvm-prefs "$1" netvm ''; qvm-prefs "$1" memory 500; qvm-prefs "$1" maxmem 500; qvm-prefs "$1" vcpus 1
done
cat > /etc/qubes/policy.d/10-u21-vm.policy <<'EOF'
qubes.Filecopy * patched-a patched-b allow
qubes.Filecopy * stock-a stock-b allow
u21.Zero * patched-a patched-b allow
u21.Zero * stock-a stock-b allow
EOF
echo "== setup done $(date -u +%FT%TZ)"
