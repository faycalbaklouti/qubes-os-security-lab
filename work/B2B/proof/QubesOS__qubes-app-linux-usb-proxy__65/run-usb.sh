#!/bin/bash
# dom0 (bare-metal-lab), run under flock /root/e2e/LOCK: qubes-usb-proxy-dom0 attach/detach. Usage: run-usb.sh <label>
L=$1; B=e2e-b2b-usb; F=e2e-b2b-front
echo "### run $L $(date -u +%FT%TZ) host=$(hostname) dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
echo "### $(rpm -q qubes-usb-proxy-dom0 qubes-core-dom0 python3-qubesadmin | tr '\n' ' ') xen $(xl info | awk '/xen_version/{print $3}')"
echo "### core3ext.py md5: $(md5sum /usr/lib/python3*/site-packages/qubesusbproxy/core3ext.py | cut -c1-32)"
PORT=$(qvm-device usb list $B 2>/dev/null | awk '/Composite Gadget/{print $1; exit}')
echo '$ qvm-usb list'; qvm-usb list 2>&1 | grep -E "BACKEND|$B"
attached() { echo "\$ python3 -c \"for d in qubesadmin.Qubes().domains['$F'].devices['usb'].get_attached_devices(): ...\""; python3 -c "
import qubesadmin; app = qubesadmin.Qubes()
for d in app.domains['$F'].devices['usb'].get_attached_devices():
    print('  get_attached_devices($F): backend_domain=%s port_id=%s description=%r' % (d.backend_domain.name, d.port_id, d.device.description))"; }
echo; echo "## A. attach then detach"
echo "\$ qvm-usb attach $F $PORT"; qvm-usb attach $F $PORT; echo "rc=$?"
sleep 2; attached
echo "\$ qvm-usb detach $F $PORT"; qvm-usb detach $F $PORT; echo "rc=$?"
sleep 2; echo '$ qvm-usb list'; qvm-usb list 2>&1 | grep -E "$B"
echo "--- frontend sees: $(qvm-run -p $F 'lsusb | grep -c 1d6b:0104')  (lsusb count of the stick in $F)"
echo "\$ qvm-usb detach $F    (detach all)"; qvm-usb detach $F; echo "rc=$?"
sleep 2; echo "--- frontend sees: $(qvm-run -p $F 'lsusb | grep -c 1d6b:0104')"
echo; echo "## B. device attached before qubesd restart, then detach"
echo "\$ qvm-usb attach $F $PORT"; qvm-usb attach $F $PORT; echo "rc=$?"; sleep 2
echo '$ systemctl restart qubesd'; systemctl restart qubesd; sleep 6; until qvm-ls dom0 >/dev/null 2>&1; do sleep 2; done
attached
echo "\$ qvm-usb detach $F $PORT"; qvm-usb detach $F $PORT; echo "rc=$?"
sleep 2; echo "--- frontend sees: $(qvm-run -p $F 'lsusb | grep -c 1d6b:0104')"
qvm-usb detach $F >/dev/null 2>&1; sleep 1
[ "$(qvm-run -p $F 'lsusb | grep -c 1d6b:0104')" = 0 ] || { echo '(cleanup: stick still in frontend; qvm-shutdown --wait + qvm-start of the frontend)'; qvm-shutdown --wait $F; qvm-start $F; }
echo "--- after cleanup frontend sees: $(qvm-run -p $F 'lsusb | grep -c 1d6b:0104')"
echo "### end $L $(date -u +%FT%TZ)"
