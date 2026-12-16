#!/bin/bash
# dom0, under flock /root/e2e/LOCK: attachment listing with qubes-usb-proxy-dom0. Usage: run-v3.sh <label>
L=$1; B=e2e-v3usb-back; F=e2e-v3usb-front
echo "### run $L $(date -u +%FT%TZ) dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
echo "### $(rpm -q qubes-usb-proxy-dom0 qubes-core-dom0 python3-qubesadmin | tr '\n' ' ') xen $(xl info | awk '/xen_version/{print $3}')"
PORT=$(qvm-device usb list $B 2>/dev/null | awk '/Composite Gadget/{print $1; exit}')
echo "### device: $PORT"
attached() {
  echo "\$ get_attached_devices($F)"
  python3 -c "
import qubesadmin; app = qubesadmin.Qubes()
devs = list(app.domains['$F'].devices['usb'].get_attached_devices())
print('  %d attached' % len(devs))
for d in devs:
    print('  backend_domain=%s port_id=%s' % (d.backend_domain.name, d.port_id))"
  echo "\$ qvm-usb list $B"; qvm-usb list $B 2>&1 | grep -v '^BACKEND'
}
seen() { echo "--- frontend lsusb count of the stick: $(qvm-run -p $F 'lsusb | grep -c 1d6b:0104')"; }
reset_front() {
  qvm-usb detach $F >/dev/null 2>&1; sleep 1
  [ "$(qvm-run -p $F 'lsusb | grep -c 1d6b:0104')" = 0 ] || { echo '(cleanup: restart frontend)'; qvm-shutdown --wait $F; qvm-start $F; }
}
restart_qubesd() { systemctl restart qubesd; sleep 6; until qvm-ls dom0 >/dev/null 2>&1; do sleep 2; done; }

echo; echo "## A. attach then detach"
echo "\$ qvm-usb attach $F $PORT"; qvm-usb attach $F $PORT; echo "rc=$?"; sleep 2
attached
echo "\$ qvm-usb detach $F $PORT"; qvm-usb detach $F $PORT; echo "rc=$?"; sleep 2
seen; reset_front

echo; echo "## B. attached before a qubesd restart, then detach"
echo "\$ qvm-usb attach $F $PORT"; qvm-usb attach $F $PORT; echo "rc=$?"; sleep 2
echo '$ systemctl restart qubesd'; restart_qubesd
attached
echo "\$ qvm-usb detach $F $PORT"; qvm-usb detach $F $PORT; echo "rc=$?"; sleep 2
seen; reset_front; restart_qubesd

echo; echo "## C. failed attach (qubes.USBAttach moved away in the frontend)"
qvm-run -p -u root $F 'mv /etc/qubes-rpc/qubes.USBAttach /root/qubes.USBAttach.off'
echo "\$ qvm-usb attach $F $PORT"; qvm-usb attach $F $PORT; echo "rc=$?"; sleep 2
attached; seen
qvm-run -p -u root $F 'mv /root/qubes.USBAttach.off /etc/qubes-rpc/qubes.USBAttach'
echo "(service restored)"
echo "\$ qvm-usb attach $F $PORT"; qvm-usb attach $F $PORT; echo "rc=$?"; sleep 2
attached; seen; reset_front; restart_qubesd

echo; echo "## D. failed detach (qubes.USBDetach replaced by 'exit 1' in the backend)"
echo "\$ qvm-usb attach $F $PORT"; qvm-usb attach $F $PORT; echo "rc=$?"; sleep 2
qvm-run -p -u root $B 'mv /etc/qubes-rpc/qubes.USBDetach /root/qubes.USBDetach.off; printf "#!/bin/sh\nexit 1\n" > /etc/qubes-rpc/qubes.USBDetach; chmod +x /etc/qubes-rpc/qubes.USBDetach'
echo "\$ qvm-usb detach $F $PORT"; qvm-usb detach $F $PORT; echo "rc=$?"; sleep 2
attached; seen
qvm-run -p -u root $B 'mv /root/qubes.USBDetach.off /etc/qubes-rpc/qubes.USBDetach'
echo "(service restored)"
echo "\$ qvm-usb detach $F $PORT"; qvm-usb detach $F $PORT; echo "rc=$?"; sleep 2
attached; seen; reset_front; restart_qubesd
echo "### end $L $(date -u +%FT%TZ)"
