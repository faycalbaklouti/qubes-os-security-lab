. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "V: versions and baseline of this dom0"
cat /etc/qubes-release
uname -r
xl info | grep -E '^(xen_major|xen_minor|xen_extra|xen_changeset|free_memory|total_memory)'
rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 qubes-core-qrexec python3-qubesadmin qubes-core-admin-client qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-db-dom0 qubes-gui-daemon xen-hypervisor python3 2>&1
rpm -qa 'libvirt-daemon*' | sort
rpm -q --changelog qubes-core-dom0 | head -8
echo "--- rpm -V baseline (the same lines must come back at the end of the run)"
rpm -V qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-core-qrexec-dom0
echo "(rpm -V rc=$?)"
echo "--- sha256 of installed files"
P=$(python3 -c 'import os, qubes; print(os.path.dirname(qubes.__file__))')
for f in vm/appvm.py vm/dispvm.py vm/qubesvm.py __init__.py events.py features.py ext/vm_config.py api/internal.py api/misc.py app.py; do
    sha256sum "$P/$f"
done
for m in qubeswhonix qubeskicksecure; do
    python3 -c "import $m; print($m.__file__)" 2>/dev/null | xargs -r sha256sum
done
echo "--- qubes"
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE,NETVM
for p in clockvm default_netvm updatevm default_dispvm default_template; do
    echo "qubes-prefs $p: $(qubes-prefs $p 2>&1)"
done
echo "--- policy files"
ls -la /etc/qubes/policy.d/
echo "--- qubesd"
systemctl is-active qubesd
systemctl show -p ActiveEnterTimestamp -p NRestarts -p Environment qubesd
echo "--- shared-host state"
quiet_check
tail -5 /root/e2e/SWAP.log 2>/dev/null
echo "# END V"
