#!/bin/bash
set -euo pipefail
echo "=== REAL UNMODIFIED QREXEC-DAEMON TOCTOU TEST (3 ARMS: baseline -> patched -> revert) ==="
echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "env_note=nested Qubes OS 4.3.2 lab (qubes-udrver on aws4), stock qubes-core-dom0 4.3.53, KSM on at L0"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 xen-hypervisor

run_qrexec_arm() {
  local label="$1"
  local rpmfile="$2"
  echo "=== ARM: $label ==="
  pkill -9 -f 'qrexec-daemon.*e2e-udrver-v1' 2>/dev/null || true
  if qvm-check --running e2e-udrver-v1 2>/dev/null; then
    qvm-kill e2e-udrver-v1 || true
    sleep 2
  fi
  rpm -Uvh --force "$rpmfile"
  rpm -q qubes-libvchan-xen
  sha256sum /usr/lib64/libvchan-xen.so.1

  qvm-start e2e-udrver-v1
  qvm-run -u root --pass-io e2e-udrver-v1 'cat > /rw/qrexec_recv_probe && chmod 0755 /rw/qrexec_recv_probe' < /root/udrver/qrexec_recv_probe.fc44
  local qpid domid
  qpid=$(pgrep -f "qrexec-daemon.*e2e-udrver-v1" | head -n 1)
  domid=$(qvm-prefs e2e-udrver-v1 xid)
  echo "domid=$domid qrexec_daemon_pid=$qpid"
  if [ "$label" = "BASELINE" ]; then
    echo "--- qrexec-daemon resource check (threads & fds with #48) ---"
    grep -E '^(Name|Threads|FDSize):' "/proc/$qpid/status" || true
    ls -l "/proc/$qpid/fd" 2>/dev/null || true
  fi

  qvm-run -p -u root e2e-udrver-v1 'setsid -f sh -c "sleep 0.4; systemctl stop qubes-qrexec-agent; exec /rw/qrexec_recv_probe" >/tmp/qrecv.log 2>&1 </dev/null' </dev/null || true

  local parked=NO
  local hit=0
  for t in $(seq 1 150); do
    if ! kill -0 "$qpid" 2>/dev/null; then
      break
    fi
    local wc
    wc=$(cat "/proc/$qpid/wchan" 2>/dev/null || echo GONE)
    if [ "$wc" = "evtchn_read" ]; then
      parked=YES
      hit=$t
      break
    fi
    sleep 0.1
  done
  if [ "$parked" = "YES" ]; then
    qvm-run -p -u root e2e-udrver-v1 'pkill -STOP -f qrexec_recv_probe || true' </dev/null 2>/dev/null || true
    sleep 0.3
  fi
  echo "before_kill: qpid=$qpid parked_in_evtchn_read=$parked hit_step=$hit alive=$(kill -0 $qpid 2>/dev/null && echo YES || echo NO) wchan=$(cat /proc/$qpid/wchan 2>/dev/null || echo GONE)"
  cat "/proc/$qpid/stack" 2>/dev/null | head -n 8 || true

  qvm-kill e2e-udrver-v1
  sleep 10
  if kill -0 "$qpid" 2>/dev/null; then
    echo "AFTER_10S_${label}: REAL_QREXEC_DAEMON=STUCK pid=$qpid wchan=$(cat /proc/$qpid/wchan 2>/dev/null)"
    cat "/proc/$qpid/stack" 2>/dev/null | head -n 8 || true
    echo "--- xl list 10s after qvm-kill ---"
    xl list
    kill -9 "$qpid" || true
    sleep 2
    echo "--- xl list after kill -9 ---"
    xl list
  else
    echo "AFTER_10S_${label}: REAL_QREXEC_DAEMON=EXITED"
    echo "--- xl list 10s after qvm-kill ---"
    xl list
  fi
  echo "--- qrexec.e2e-udrver-v1.log tail ---"
  tail -n 8 /var/log/qubes/qrexec.e2e-udrver-v1.log 2>/dev/null || true
}

run_qrexec_arm BASELINE /root/udrver/qubes-libvchan-xen-4.2.8.866285a-1.fc41.x86_64.rpm
run_qrexec_arm PATCHED /root/udrver/qubes-libvchan-xen-4.2.8.866285a.fix-1.fc41.x86_64.rpm
run_qrexec_arm REVERT /root/udrver/qubes-libvchan-xen-4.2.8.866285a-1.fc41.x86_64.rpm
echo "QREXEC_RECV_TOCTOU_ALL_DONE"
