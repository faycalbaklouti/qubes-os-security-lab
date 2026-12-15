echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) lab=u63 (nested R4.4 on aws4, KSM on at L0)"
timeout 1500 qubes-dom0-update -y --enablerepo=qubes-dom0-current-testing < /dev/null 2>&1 | grep -v -E '^\s*(Downloading|\[|>>>)' | tail -30
echo '--- after'
rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client qubes-usb-proxy-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure
systemctl is-active qubesd; systemctl show -p ActiveEnterTimestamp qubesd
rpm -V qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure && echo RPMV_CLEAN
for f in vm/appvm.py vm/dispvm.py vm/qubesvm.py __init__.py events.py features.py ext/vm_config.py api/internal.py api/misc.py app.py; do sha256sum /usr/lib/python3*/site-packages/qubes/$f; done
rpm -q --changelog qubes-core-dom0 | head -5
