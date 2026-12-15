#!/bin/bash
set -euo pipefail

echo "=== LEAD 2 (qubes-core-vchan-xen#48) - ARM 3: REVERT TO BASELINE (866285adb878) ==="
echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "env_note=nested Qubes OS 4.3.2 lab (qubes-udrver on aws4), KSM on at L0"

pkill -9 -f '/root/udrver/vchan_dom0_test' 2>/dev/null || true
rm -f /tmp/dom0_*.log
if qvm-check --running e2e-udrver-v1 2>/dev/null; then
  qvm-kill e2e-udrver-v1 || true
  sleep 2
fi

rpm -Uvh --force /root/udrver/qubes-libvchan-xen-4.2.8.866285a-1.fc41.x86_64.rpm
rpm -q qubes-libvchan-xen
sha256sum /usr/lib64/libvchan-xen.so.1

qvm-start e2e-udrver-v1
DOMID=$(qvm-prefs e2e-udrver-v1 xid)
QPID=$(pgrep -f "qrexec-daemon.*e2e-udrver-v1" | head -n 1)
echo "v1 domid=$DOMID qrexec_pid=$QPID"

park_direct() {
  local mode="$1"
  local gmode="$2"
  local port="$3"
  local varname="$4"
  qvm-run -p -u root e2e-udrver-v1 "setsid -f /rw/flipper $gmode $port 64 >/tmp/flip_${mode}.log 2>&1 </dev/null" </dev/null
  sleep 1
  /root/udrver/vchan_dom0_test "$mode" "$DOMID" "$port" 5000000 64 > "/tmp/dom0_${mode}.log" 2>&1 &
  local dpid=$!
  local parked=NO
  for t in $(seq 1 100); do
    if ! kill -0 $dpid 2>/dev/null; then
      break
    fi
    if [ "$(cat /proc/$dpid/wchan 2>/dev/null || echo GONE)" = "evtchn_read" ]; then
      parked=YES
      break
    fi
    sleep 0.1
  done
  qvm-run -p -u root e2e-udrver-v1 "pkill -STOP -f 'flipper $gmode $port' || true" </dev/null
  sleep 0.3
  echo "  $mode pid=$dpid parked_in_evtchn_read=$parked wchan=$(cat /proc/$dpid/wchan 2>/dev/null || echo GONE)"
  eval "$varname=$dpid"
}

park_direct send flip-send 4211 PID_SEND
park_direct recv flip-recv 4212 PID_RECV

qvm-run -p -u root e2e-udrver-v1 'setsid -f sh -c "sleep 0.5; systemctl stop qubes-qrexec-agent; exec /rw/flipper qrexec-flip 512" >/tmp/qrexec_flip.log 2>&1 </dev/null' </dev/null || true
QPARKED=NO
for t in $(seq 1 150); do
  if ! kill -0 $QPID 2>/dev/null; then
    break
  fi
  if [ "$(cat /proc/$QPID/wchan 2>/dev/null || echo GONE)" = "evtchn_read" ]; then
    QPARKED=YES
    break
  fi
  sleep 0.1
done
echo "QREXEC pid=$QPID parked_in_evtchn_read=$QPARKED wchan=$(cat /proc/$QPID/wchan 2>/dev/null || echo GONE)"

qvm-kill e2e-udrver-v1
sleep 10
for pair in "SEND:$PID_SEND" "RECV:$PID_RECV" "QREXEC:$QPID"; do
  name="${pair%%:*}"
  pid="${pair##*:}"
  if kill -0 "$pid" 2>/dev/null; then
    echo "AFTER_10S $name pid=$pid STATUS=STUCK wchan=$(cat /proc/$pid/wchan 2>/dev/null)"
  else
    echo "AFTER_10S $name pid=$pid STATUS=EXITED"
  fi
done
echo "=== XL LIST 10s AFTER qvm-kill (REVERT ARM) ==="
xl list

for pid in "$PID_SEND" "$PID_RECV" "$QPID"; do
  if kill -0 "$pid" 2>/dev/null; then
    kill -9 "$pid" || true
  fi
done
sleep 2
echo "=== XL LIST AFTER kill -9 ==="
xl list
echo "ARM3_DONE"
