#!/bin/bash
# dom0, under flock /root/e2e/LOCK: attach and detach with qubes-usb-proxy-dom0. Usage: run-v4.sh <label>
L=$1; B=e2e-v4usb-back; F=e2e-v4usb-front
cd /root/e2e/V4USB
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
run() { echo "\$ $*"; "$@"; echo "rc=$?"; sleep 2; }
reset_front() {
  qvm-usb detach $F >/dev/null 2>&1; sleep 1
  [ "$(qvm-run -p $F 'lsusb | grep -c 1d6b:0104')" = 0 ] || { echo '(cleanup: restart frontend)'; qvm-shutdown --wait $F; qvm-start $F; }
}
restart_qubesd() { systemctl restart qubesd; sleep 6; until qvm-ls dom0 >/dev/null 2>&1; do sleep 2; done; }

echo; echo "## A. attach then detach"
run qvm-usb attach $F $PORT
attached
run qvm-usb detach $F $PORT
attached; seen; reset_front

echo; echo "## B. attached before a qubesd restart, then detach"
run qvm-usb attach $F $PORT
echo '$ systemctl restart qubesd'; restart_qubesd
attached
run qvm-usb detach $F $PORT
seen; reset_front; restart_qubesd

echo; echo "## C. failed attach (qubes.USBAttach moved away in the frontend)"
qvm-run -p -u root $F 'mv /etc/qubes-rpc/qubes.USBAttach /root/qubes.USBAttach.off'
run qvm-usb attach $F $PORT
attached; seen
qvm-run -p -u root $F 'mv /root/qubes.USBAttach.off /etc/qubes-rpc/qubes.USBAttach'
echo "(service restored)"
run qvm-usb attach $F $PORT
attached; seen; reset_front; restart_qubesd

echo; echo "## D. failed detach (qubes.USBDetach replaced by 'exit 1' in the backend)"
run qvm-usb attach $F $PORT
qvm-run -p -u root $B 'mv /etc/qubes-rpc/qubes.USBDetach /root/qubes.USBDetach.off; printf "#!/bin/sh\nexit 1\n" > /etc/qubes-rpc/qubes.USBDetach; chmod +x /etc/qubes-rpc/qubes.USBDetach'
run qvm-usb detach $F $PORT
attached; seen
qvm-run -p -u root $B 'mv /root/qubes.USBDetach.off /etc/qubes-rpc/qubes.USBDetach'
echo "(service restored)"
run qvm-usb detach $F $PORT
attached; seen; reset_front; restart_qubesd

echo; echo "## E. attach while the frontend is paused"
run qvm-pause $F
run qvm-usb attach $F $PORT
attached
run qvm-unpause $F
run qvm-usb attach $F $PORT
attached; seen
run qvm-usb detach $F $PORT
attached; seen; reset_front; restart_qubesd

echo; echo "## F. detach while the backend is paused"
run qvm-usb attach $F $PORT
run qvm-pause $B
run qvm-usb detach $F $PORT
attached
run qvm-unpause $B
run qvm-usb detach $F $PORT
attached; seen; reset_front; restart_qubesd

listen() { python3 -u events.py $F > events-$L-$1.txt 2>&1 & EP=$!; sleep 4; }
counted() {
  sleep 4; kill $EP; wait $EP 2>/dev/null
  echo "--- events of $F:"; sed 's/^/    /' events-$L-$1.txt
  echo "--- counted: device-attach:usb $(grep -c ' device-attach:usb ' events-$L-$1.txt), device-detach:usb $(grep -c ' device-detach:usb ' events-$L-$1.txt)"
}

echo; echo "## G. 5 attach and detach cycles, with the events the frontend gets"
listen G
for i in 1 2 3 4 5; do
  qvm-usb attach $F $PORT; echo "cycle $i attach rc=$?"; sleep 2
  qvm-usb detach $F $PORT; echo "cycle $i detach rc=$?"; sleep 2
done
counted G
attached; seen; reset_front

echo; echo "## H. detach that disconnects the device and then fails (qubes.USBDetach runs the real detach, then exits 1)"
run qvm-usb attach $F $PORT
qvm-run -p -u root $B 'mv /etc/qubes-rpc/qubes.USBDetach /root/qubes.USBDetach.off; printf "#!/bin/sh\n/root/qubes.USBDetach.off\nexit 1\n" > /etc/qubes-rpc/qubes.USBDetach; chmod +x /etc/qubes-rpc/qubes.USBDetach'
listen H
run qvm-usb detach $F $PORT
counted H
attached; seen
qvm-run -p -u root $B 'mv /root/qubes.USBDetach.off /etc/qubes-rpc/qubes.USBDetach'
echo "(service restored)"
reset_front; restart_qubesd

echo; echo "## I. two detaches of the device at once"
run qvm-usb attach $F $PORT
listen I
echo "\$ qvm-usb detach $F $PORT & qvm-usb detach $F $PORT"
qvm-usb detach $F $PORT > i1.out 2>&1 & P1=$!
qvm-usb detach $F $PORT > i2.out 2>&1 & P2=$!
wait $P1; R1=$?; wait $P2; R2=$?
echo "first:  rc=$R1 $(cat i1.out)"; echo "second: rc=$R2 $(cat i2.out)"
counted I
attached; seen; reset_front
echo "### end $L $(date -u +%FT%TZ)"
