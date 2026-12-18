#!/bin/bash
# R4.3 lab dom0 setup (as root), after initial setup: dom0 update from current and security-testing, the original
# qubes-core-dom0 package kept for the restores, halted AppVMs up to 316 qubes, every qube defined in libvirt.
# usage: systemd-run --unit rev1046-setup bash /root/rev1046/setup-r43.sh
set -u
D=/root/rev1046
O=$D/results
mkdir -p "$O"
exec > "$O/setup.log" 2>&1
pkgs="qubes-core-dom0 qubes-core-admin-client qubes-core-qrexec-dom0 python3 xen-hypervisor libvirt-daemon-driver-libxl kernel"
echo "== setup start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
echo "before update: $(rpm -q $pkgs | tr '\n' ' ')"
qubes-dom0-update -y --enablerepo=qubes-dom0-security-testing > "$O/dom0-update.log" 2>&1
echo "qubes-dom0-update exit $?"
echo "after update: $(rpm -q $pkgs | tr '\n' ' ')"
v=$(rpm -q --qf '%{VERSION}-%{RELEASE}' qubes-core-dom0)
orig=/var/lib/qubes/updates/rpm/qubes-core-dom0-$v.noarch.rpm
[ -f "$orig" ] || orig=$D/rpms/qubes-core-dom0-$v.noarch.rpm
[ -f "$orig" ] || { echo "SETUP_FAILED no package file for qubes-core-dom0-$v"; exit 1; }
echo "$orig" > "$D/ORIG_RPM"
echo "original package $orig sha256 $(sha256sum "$orig" | cut -c1-16); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"
base=$(qvm-ls --raw-list | wc -l)
add=$((316 - base))
echo "qubes before: $base: $(qvm-ls --raw-list | tr '\n' ' ')"
bash "$D/add-qubes.sh" 0 $((add - 1)) > "$O/add-qubes.log" 2>&1
tail -1 "$O/add-qubes.log"
printf 'e2e-pqs-%03d\n' $((add - 1)) > "$D/LAST_QUBE"
echo "$base" > "$D/BASE_QUBES"
python3 "$D/define-qubes.py"
echo "qubes $(qvm-ls --raw-list | wc -l), libvirt domains $(virsh -c xen:/// list --all --name | grep -c .), running $(qvm-ls --running --raw-list | tr '\n' ' ')"
echo "== setup end $(date -u +%FT%TZ)"
touch "$O/done-setup"
