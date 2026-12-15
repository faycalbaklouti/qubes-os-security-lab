#!/bin/bash
# an earlier audit lane live chain check with an upstream QtSvg regression input; creates and removes test-updatevm.
set -u
cd /root/test/live
VM=test-updatevm
echo "date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run) (nested lab on the KVM host: KSM on at L0)"
rpm -q qubes-manager qubes-core-admin-client qt6-qtbase-gui qt6-qtsvg python3-pyqt6
echo "global updatevm (unchanged): $(qubes-prefs updatevm)"
qvm-create --class AppVM --template debian-13-xfce --label red --prop memory=500 --prop maxmem=500 --prop netvm= $VM || exit 1
qvm-start $VM || { qvm-remove -f $VM; exit 1; }
qvm-run -q -u root --pass-io $VM 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/qubes.TemplateSearch && chmod 755 /usr/local/etc/qubes-rpc/qubes.TemplateSearch' < fake-qubes.TemplateSearch-6210
echo "service in $VM:"; qvm-run -q -u root --pass-io $VM 'sha256sum /usr/local/etc/qubes-rpc/qubes.TemplateSearch'
echo
echo '$ python3 live_template_upstream_input_dom0.py' $VM
timeout 400 python3 live_template_upstream_input_dom0.py $VM 2>&1
echo "exit=$?"
qvm-shutdown --wait --timeout 120 $VM
qvm-remove -f $VM
rm -f entry-test-*.json
echo "removed: $(qvm-ls --raw-list | grep -c "^$VM\$") qubes named $VM remain; global updatevm: $(qubes-prefs updatevm)"
