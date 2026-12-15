#!/bin/bash
set -euo pipefail

echo "=== LEAD 2 (qubes-core-vchan-xen#48) - ARM 1: BASELINE (866285adb878) ==="
echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "hostname=$(hostname)"
echo "env_note=nested Qubes OS 4.3.2 lab (qubes-udrver on aws4), KSM on at L0"
uname -a
xl info | grep -E 'xen_version|total_memory|free_memory|nr_cpus'

echo "=== Cleanup any leftover processes from prior attempt ==="
pkill -9 -f '/root/udrver/vchan_dom0_test' 2>/dev/null || true
rm -f /tmp/dom0_*.log
if qvm-check --running e2e-udrver-v2 2>/dev/null; then
  qvm-kill e2e-udrver-v2 || true
  sleep 2
fi

rpm -Uvh --force /root/udrver/qubes-libvchan-xen-4.2.8.866285a-1.fc41.x86_64.rpm
rpm -q qubes-libvchan-xen qubes-core-qrexec-dom0 xen-hypervisor qubes-core-dom0
sha256sum /usr/lib64/libvchan-xen.so.1

echo "=== [1a] Start e2e-udrver-v1, stage flipper, and run CONTROL arm (honest blocked peer) ==="
if ! qvm-check --running e2e-udrver-v1 2>/dev/null; then
  qvm-start e2e-udrver-v1
fi
qvm-run -u root --pass-io e2e-udrver-v1 'rm -f /rw/flipper && cat > /rw/flipper && chmod 0755 /rw/flipper && sha256sum /rw/flipper && ldd /rw/flipper' < /root/udrver/vchan_guest_flipper.fc44
DOMID=$(qvm-prefs e2e-udrver-v1 xid)
echo "v1 domid=$DOMID"

qvm-run -p -u root e2e-udrver-v1 'setsid -f /rw/flipper control 4200 >/tmp/flip_ctrl.log 2>&1 </dev/null' </dev/null
sleep 1
/root/udrver/vchan_dom0_test control-send "$DOMID" 4200 > /tmp/dom0_ctrl.log 2>&1 &
PID_CTRL=$!
sleep 2
echo "CTRL before kill: pid=$PID_CTRL alive=$(kill -0 $PID_CTRL 2>/dev/null && echo YES || echo NO) wchan=$(cat /proc/$PID_CTRL/wchan 2>/dev/null || echo GONE)"
cat /proc/$PID_CTRL/stack 2>/dev/null | head -n 6 || true
qvm-kill e2e-udrver-v1
sleep 4
echo "CTRL 4s after kill: pid=$PID_CTRL alive=$(kill -0 $PID_CTRL 2>/dev/null && echo YES || echo NO)"
cat /tmp/dom0_ctrl.log || true
echo "xl list after control kill:"
xl list
if kill -0 $PID_CTRL 2>/dev/null; then kill -9 $PID_CTRL || true; fi

echo "=== [1b] MARMAREK CHECKS (Xen 4.19 @releaseDomain wakeup / no spin; pause/unpause) ==="
qvm-start e2e-udrver-v1
qvm-start e2e-udrver-v2
QPID=$(pgrep -f "qrexec-daemon.*e2e-udrver-v1" | head -n 1)
echo "v1 qrexec-daemon pid=$QPID"
STAT1=$(awk '{print $14+$15}' /proc/$QPID/stat)
qvm-shutdown --wait e2e-udrver-v2
sleep 3
STAT2=$(awk '{print $14+$15}' /proc/$QPID/stat)
echo "v1 qrexec-daemon after v2 shutdown: alive=$(kill -0 $QPID 2>/dev/null && echo YES || echo NO) cpu_ticks_delta=$((STAT2-STAT1)) wchan=$(cat /proc/$QPID/wchan 2>/dev/null || echo GONE)"
qvm-pause e2e-udrver-v1
sleep 2
qvm-unpause e2e-udrver-v1
sleep 1
echo "v1 qrexec-daemon after pause/unpause: alive=$(kill -0 $QPID 2>/dev/null && echo YES || echo NO)"
qvm-run --pass-io e2e-udrver-v1 'echo AFTER_UNPAUSE_OK'

echo "=== [1c] DIRECT TOCTOU TESTS (send, write, recv, read) ==="
DOMID=$(qvm-prefs e2e-udrver-v1 xid)
echo "v1 domid=$DOMID qrexec_pid=$QPID"

park_direct() {
  local mode="$1"
  local gmode="$2"
  local port="$3"
  local varname="$4"
  echo "--- Direct case: mode=$mode gmode=$gmode port=$port ---"
  qvm-run -p -u root e2e-udrver-v1 "setsid -f /rw/flipper $gmode $port 64 >/tmp/flip_${mode}.log 2>&1 </dev/null" </dev/null
  sleep 1
  /root/udrver/vchan_dom0_test "$mode" "$DOMID" "$port" 5000000 64 > "/tmp/dom0_${mode}.log" 2>&1 &
  local dpid=$!
  local parked=NO
  local hit_step=0
  for t in $(seq 1 100); do
    if ! kill -0 $dpid 2>/dev/null; then
      break
    fi
    local wc
    wc=$(cat /proc/$dpid/wchan 2>/dev/null || echo GONE)
    if [ "$wc" = "evtchn_read" ]; then
      parked=YES
      hit_step=$t
      break
    fi
    sleep 0.1
  done
  qvm-run -p -u root e2e-udrver-v1 "pkill -STOP -f 'flipper $gmode $port' || true" </dev/null
  sleep 0.3
  echo "  $mode pid=$dpid parked_in_evtchn_read=$parked hit_step=$hit_step alive=$(kill -0 $dpid 2>/dev/null && echo YES || echo NO) wchan=$(cat /proc/$dpid/wchan 2>/dev/null || echo GONE)"
  cat "/proc/$dpid/stack" 2>/dev/null | head -n 6 || true
  eval "$varname=$dpid"
}

park_direct send flip-send 4201 PID_SEND
park_direct write flip-send 4202 PID_WRITE
park_direct recv flip-recv 4203 PID_RECV
park_direct read flip-recv 4204 PID_READ

echo "=== [1d] TOCTOU AGAINST REAL UNMODIFIED qrexec-daemon (port 512) ==="
qvm-run -p -u root e2e-udrver-v1 'setsid -f sh -c "sleep 0.5; systemctl stop qubes-qrexec-agent; exec /rw/flipper qrexec-flip 512" >/tmp/qrexec_flip.log 2>&1 </dev/null' </dev/null || true
QPARKED=NO
QHIT=0
for t in $(seq 1 150); do
  if ! kill -0 $QPID 2>/dev/null; then
    break
  fi
  wc=$(cat /proc/$QPID/wchan 2>/dev/null || echo GONE)
  if [ "$wc" = "evtchn_read" ]; then
    QPARKED=YES
    QHIT=$t
    break
  fi
  sleep 0.1
done
echo "QREXEC pid=$QPID parked_in_evtchn_read=$QPARKED hit_step=$QHIT alive=$(kill -0 $QPID 2>/dev/null && echo YES || echo NO) wchan=$(cat /proc/$QPID/wchan 2>/dev/null || echo GONE)"
cat /proc/$QPID/stack 2>/dev/null | head -n 8 || true

echo "=== [1e] qvm-kill e2e-udrver-v1 AND OBSERVE STUCK PROCESSES + (null) DOMAIN ==="
qvm-kill e2e-udrver-v1
sleep 10

for pair in "SEND:$PID_SEND" "WRITE:$PID_WRITE" "RECV:$PID_RECV" "READ:$PID_READ" "QREXEC:$QPID"; do
  name="${pair%%:*}"
  pid="${pair##*:}"
  if kill -0 "$pid" 2>/dev/null; then
    echo "AFTER_10S $name pid=$pid STATUS=STUCK wchan=$(cat /proc/$pid/wchan 2>/dev/null)"
    cat "/proc/$pid/stack" 2>/dev/null | head -n 5 || true
  else
    echo "AFTER_10S $name pid=$pid STATUS=EXITED"
  fi
done

echo "=== DOM0 TEST LOGS ==="
for f in /tmp/dom0_send.log /tmp/dom0_write.log /tmp/dom0_recv.log /tmp/dom0_read.log; do
  echo "--- $f ---"
  cat "$f" 2>/dev/null || true
done

echo "=== XL LIST 10s AFTER qvm-kill ==="
xl list

echo "=== CLEANUP STUCK PROCESSES WITH kill -9 AND VERIFY (null) DISAPPEARS ==="
for pid in "$PID_SEND" "$PID_WRITE" "$PID_RECV" "$PID_READ" "$QPID"; do
  if kill -0 "$pid" 2>/dev/null; then
    kill -9 "$pid" || true
  fi
done
sleep 2
echo "=== XL LIST AFTER kill -9 ==="
xl list
echo "ARM1_DONE"
