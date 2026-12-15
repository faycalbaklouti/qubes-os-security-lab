echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) lab=u63 (nested R4.4 on aws4, KSM on at L0)"
cat /etc/qubes-release; uname -r
xl info | grep -E 'xen_(major|minor|extra|changeset)|^release'
rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 qubes-core-qrexec python3-qubesadmin qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-gui-daemon xen-hypervisor qubes-core-agent-dom0-updates 2>&1
echo '--- KSM in dom0 (Xen PV dom0, no KSM expected)'; cat /sys/kernel/mm/ksm/run 2>&1 || true
echo '--- installed qubes python sha256'
for f in vm/appvm.py vm/dispvm.py vm/qubesvm.py __init__.py events.py features.py ext/vm_config.py api/internal.py api/misc.py; do sha256sum /usr/lib/python3*/site-packages/qubes/$f; done
sha256sum /usr/lib/python3*/site-packages/qubeswhonix/__init__.py /usr/lib/python3*/site-packages/qubeskicksecure/__init__.py
echo '--- available updates (current-testing)'
timeout 900 qubes-dom0-update --check-only --enablerepo=qubes-dom0-current-testing < /dev/null 2>&1 | tail -40
