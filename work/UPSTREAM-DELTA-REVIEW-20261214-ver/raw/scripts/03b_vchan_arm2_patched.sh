#!/bin/bash
set -euo pipefail

echo "=== LEAD 2 (qubes-core-vchan-xen#48) - ARM 2: PATCHED (xenvchan->blocking=0 loop) ==="
echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "env_note=nested Qubes OS 4.3.2 lab (qubes-udrver on aws4), KSM on at L0"

pkill -9 -f '/root/udrver/vchan_dom0_test' 2>/dev/null || true
rm -f /tmp/dom0_*.log
if qvm-check --running e2e-udrver-v1 2>/dev/null; then
  qvm-kill e2e-udrver-v1 || true
  sleep 2
fi

rpm -Uvh --force /root/udrver/qubes-libvchan-xen-4.2.8.866285a.fix-1.fc41.x86_64.rpm
rpm -q qubes-libvchan-xen qubes-core-qrexec-dom0 xen-hypervisor
sha256sum /usr/lib64/libvchan-xen.so.1

echo "=== Start e2e-udrver-v1 with patched libvchan-xen ==="
qvm-start e2e-udrver-v1
DOMID=$(qvm-prefs e2e-udrver-v1 xid)
QPID=$(pgrep -f "qrexec-daemon.*e2e-udrver-v1" | head -n 1)
echo "v1 domid=$DOMID qrexec_pid=$QPID"

echo "=== [2a] Arm CONTROL (honest blocked peer, port 4200) ==="
qvm-run -p -u root e2e-udrver-v1 'setsid -f /rw/flipper control 4200 >/tmp/flip_ctrl.log 2>&1 </dev/null' </dev/null
sleep 1
/root/udrver/vchan_dom0_test control-send "$DOMID" 4200 > /tmp/dom0_ctrl.log 2>&1 &
PID_CTRL=$!
sleep 2
echo "CTRL pid=$PID_CTRL alive=$(kill -0 $PID_CTRL 2>/dev/null && echo YES || echo NO) wchan=$(cat /proc/$PID_CTRL/wchan 2>/dev/null || echo GONE)"

hammer_direct() {
  local mode="$1"
  local gmode="$2"
  local port="$3"
  local varname="$4"
  echo "--- Direct case (patched): mode=$mode gmode=$gmode port=$port ---"
  qvm-run -p -u root e2e-udrver-v1 "setsid -f /rw/flipper $gmode $port 64 >/tmp/flip_${mode}.log 2>&1 </dev/null" </dev/null
  sleep 1
  /root/udrver/vchan_dom0_test "$mode" "$DOMID" "$port" 5000000 64 > "/tmp/dom0_${mode}.log" 2>&1 &
  local dpid=$!
  local saw_evtchn=NO
  for t in $(seq 1 80); do
    if ! kill -0 $dpid 2>/dev/null; then
      break
    fi
    local wc
    wc=$(cat /proc/$dpid/wchan 2>/dev/null || echo GONE)
    if [ "$wc" = "evtchn_read" ]; then
      saw_evtchn=YES
      break
    fi
    sleep 0.1
  done
  qvm-run -p -u root e2e-udrver-v1 "pkill -STOP -f 'flipper $gmode $port' || true" </dev/null
  sleep 0.3
  echo "  $mode pid=$dpid saw_evtchn_read=$saw_evtchn alive=$(kill -0 $dpid 2>/dev/null && echo YES || echo NO) wchan=$(cat /proc/$dpid/wchan 2>/dev/null || echo GONE)"
  cat "/proc/$dpid/stack" 2>/dev/null | head -n 5 || true
  eval "$varname=$dpid"
}

hammer_direct send flip-send 4201 PID_SEND
hammer_direct write flip-send 4202 PID_WRITE
hammer_direct recv flip-recv 4203 PID_RECV
hammer_direct read flip-recv 4204 PID_READ

echo "=== [2d] Hammer REAL unmodified qrexec-daemon (port 512) for 12s ==="
qvm-run -p -u root e2e-udrver-v1 'setsid -f sh -c "sleep 0.5; systemctl stop qubes-qrexec-agent; exec /rw/flipper qrexec-flip 512" >/tmp/qrexec_flip.log 2>&1 </dev/null' </dev/null || true
QSAW=NO
for t in $(seq 1 120); do
  if ! kill -0 $QPID 2>/dev/null; then
    break
  fi
  wc=$(cat /proc/$QPID/wchan 2>/dev/null || echo GONE)
  if [ "$wc" = "evtchn_read" ]; then
    QSAW=YES
    break
  fi
  sleep 0.1
done
echo "QREXEC pid=$QPID saw_evtchn_read=$QSAW alive=$(kill -0 $QPID 2>/dev/null && echo YES || echo NO) wchan=$(cat /proc/$QPID/wchan 2>/dev/null || echo GONE)"
cat /proc/$QPID/stack 2>/dev/null | head -n 5 || true

echo "=== [2e] qvm-kill e2e-udrver-v1 AND VERIFY ALL PROCESSES EXIT CLEANLY ==="
qvm-kill e2e-udrver-v1
sleep 5

STUCK_COUNT=0
for pair in "CTRL:$PID_CTRL" "SEND:$PID_SEND" "WRITE:$PID_WRITE" "RECV:$PID_RECV" "READ:$PID_READ" "QREXEC:$QPID"; do
  name="${pair%%:*}"
  pid="${pair##*:}"
  if kill -0 "$pid" 2>/dev/null; then
    STUCK_COUNT=$((STUCK_COUNT+1))
    echo "AFTER_5S $name pid=$pid STATUS=STUCK wchan=$(cat /proc/$pid/wchan 2>/dev/null)"
  else
    echo "AFTER_5S $name pid=$pid STATUS=EXITED"
  fi
done
echo "STUCK_COUNT=$STUCK_COUNT"

for f in /tmp/dom0_ctrl.log /tmp/dom0_send.log /tmp/dom0_write.log /tmp/dom0_recv.log /tmp/dom0_read.log; do
  echo "--- $f ---"
  cat "$f" 2>/dev/null || true
done
echo "=== XL LIST 5s AFTER qvm-kill (EXPECT NO (null)) ==="
xl list

echo "=== [2f] MUST-KEEP-WORKING REGRESSION CHECKS ON PATCHED LIBVCHAN ==="
qvm-start e2e-udrver-v1
echo "--- 1. Basic qvm-run and qubes.WaitForSession ---"
qvm-run --pass-io e2e-udrver-v1 'echo BASIC_QREXEC_OK'
qvm-run --service e2e-udrver-v1 qubes.WaitForSession </dev/null && echo "WAITFORSESSION_OK" || echo "WAITFORSESSION_RC=$?"

echo "--- 2. 50 MiB bidirectional qrexec transfer ---"
dd if=/dev/urandom of=/tmp/reg50m.bin bs=1M count=50 status=none
H_SRC=$(sha256sum /tmp/reg50m.bin | awk '{print $1}')
qvm-run --pass-io e2e-udrver-v1 'cat > /tmp/reg50m.in && sha256sum /tmp/reg50m.in' < /tmp/reg50m.bin
qvm-run --pass-io e2e-udrver-v1 'cat /tmp/reg50m.in && rm -f /tmp/reg50m.in' > /tmp/reg50m.out
H_DST=$(sha256sum /tmp/reg50m.out | awk '{print $1}')
rm -f /tmp/reg50m.bin /tmp/reg50m.out
echo "50MB_ROUNDTRIP src=$H_SRC dst=$H_DST match=$([ "$H_SRC" = "$H_DST" ] && echo YES || echo NO)"

echo "--- 3. Pause and unpause during active qrexec call ---"
qvm-run --pass-io e2e-udrver-v1 'echo PAUSE_START; sleep 4; echo PAUSE_END' > /tmp/reg_pause.log 2>&1 &
RPID=$!
sleep 1
qvm-pause e2e-udrver-v1
sleep 2
qvm-unpause e2e-udrver-v1
wait $RPID
echo "PAUSE_RESUME_OUT=$(tr '\n' ' ' < /tmp/reg_pause.log)"
rm -f /tmp/reg_pause.log

echo "--- 4. qrexec-client -w 5 against a qube whose agent stops responding ---"
qvm-run -p -u root e2e-udrver-v1 'setsid -f sh -c "sleep 0.5; systemctl stop qubes-qrexec-agent" >/dev/null 2>&1 </dev/null' </dev/null || true
sleep 2
T0=$(date +%s)
set +e
timeout 20 /usr/lib/qubes/qrexec-client -w 5 -d e2e-udrver-v1 user:echo SHOULD_TIMEOUT </dev/null
RC_W5=$?
set -e
T1=$(date +%s)
echo "QREXEC_CLIENT_W5 rc=$RC_W5 elapsed_s=$((T1-T0))"

echo "--- 5. Shutdown/cleanup ---"
qvm-kill e2e-udrver-v1 || true
sleep 2
qvm-start e2e-udrver-v1
qvm-shutdown --wait e2e-udrver-v1
sleep 2
xl list
echo "ARM2_DONE"
