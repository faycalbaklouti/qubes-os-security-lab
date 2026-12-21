#!/bin/bash
set -euo pipefail
R=/srv/qubes-lab/runs/completion-20261212/XL-025
MAP=$R/logs/xen-syms-4.22.0.map
QMP_PY=$R/scripts/qmp_capture.py

run_r44() {
  local name=$1 log=$2
  echo "=== START $name ===" | tee "$log"
  XEN_ARGS="arat=0 hpetbroadcast" xenlab start "$name" xen44 release >> "$log" 2>&1
  xenlab copy "$name" "$R/scripts/upload_cx.c" /root/upload_cx.c < /dev/null
  xenlab copy "$name" "$R/scripts/xl025-hpet-wrap" /opt/xtf/tests/xl025-hpet-wrap < /dev/null
  xenlab ssh "$name" "
    set -e
    echo BOOT_ID=\$(cat /proc/sys/kernel/random/boot_id) KSM=\$(cat /sys/kernel/mm/ksm/run)
    xl info | grep -E 'xen_version|xen_scheduler|virt_caps|nr_cpus|xen_commandline|cc_compiler|build_id'
    gcc -O2 -Wall -Wextra -I/usr/local/include -I/usr/include -o /root/upload_cx /root/upload_cx.c
    make -C /opt/xtf -j4 >/dev/null
    xl vcpu-pin 0 all 1
    /root/upload_cx 0x4 0x414 0
    /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example | tail -n 3
    sync
    rm -f /var/log/xen/console/guest-test-hvm64-xl025-hpet-wrap.log
    xl create /opt/xtf/tests/xl025-hpet-wrap/test-hvm64-xl025-hpet-wrap.cfg
    echo LAUNCHED_$name
  " < /dev/null >> "$log" 2>&1

  local qmp=/srv/qubes-lab/xenlab/run/$name/qmp.sock
  for i in $(seq 1 210); do
    if ! timeout 2 xenlab ssh "$name" "true" < /dev/null 2>/dev/null; then
      echo "$name HOST_UNRESPONSIVE at t=${i}s ($(date -u +%FT%TZ))" | tee -a "$log"
      echo "=== SNAPSHOT 1 ===" >> "$log"
      python3 "$QMP_PY" "$qmp" "$MAP" >> "$log" 2>&1
      echo "=== SLEEP 5s FOR SNAPSHOT 2 ===" >> "$log"
      sleep 5
      echo "=== SNAPSHOT 2 (t+5s) ===" >> "$log"
      python3 "$QMP_PY" "$qmp" "$MAP" >> "$log" 2>&1
      cp "/srv/qubes-lab/xenlab/run/$name/serial.log" "$R/logs/$name.serial.log"
      xenlab stop "$name" >> "$log" 2>&1
      echo "DONE_${name}_REPRODUCED"
      return 0
    fi
    if timeout 2 xenlab ssh "$name" "grep -qE 'SWEEP_DONE|Test result:' /var/log/xen/console/guest-test-hvm64-xl025-hpet-wrap.log 2>/dev/null" < /dev/null 2>/dev/null; then
      xenlab ssh "$name" "cat /var/log/xen/console/guest-test-hvm64-xl025-hpet-wrap.log" < /dev/null >> "$log" 2>&1
      cp "/srv/qubes-lab/xenlab/run/$name/serial.log" "$R/logs/$name.serial.log"
      xenlab stop "$name" >> "$log" 2>&1
      echo "DONE_${name}_NOHANG"
      return 0
    fi
    sleep 1
  done
  xenlab stop "$name" >> "$log" 2>&1 || true
  echo "DONE_${name}_TIMEOUT"
}

run_r43() {
  local name=XL-025-v020-r43 log=$R/logs/V-020-01-r43-control.log
  echo "=== START $name ===" | tee "$log"
  XEN_ARGS="arat=0 hpetbroadcast" xenlab start "$name" xen43 release >> "$log" 2>&1
  xenlab copy "$name" "$R/scripts/upload_cx.c" /root/upload_cx.c < /dev/null
  xenlab copy "$name" "$R/scripts/xl025-hpet-wrap" /opt/xtf/tests/xl025-hpet-wrap < /dev/null
  xenlab ssh "$name" "
    set -e
    echo BOOT_ID=\$(cat /proc/sys/kernel/random/boot_id) KSM=\$(cat /sys/kernel/mm/ksm/run)
    xl info | grep -E 'xen_version|xen_scheduler|virt_caps|nr_cpus|xen_commandline|cc_compiler|build_id'
    gcc -O2 -Wall -Wextra -I/usr/local/include -I/usr/include -o /root/upload_cx /root/upload_cx.c
    make -C /opt/xtf -j4 >/dev/null
    xl vcpu-pin 0 all 1
    /root/upload_cx 0x4 0x414 0
    /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example | tail -n 3
    sync
    rm -f /var/log/xen/console/guest-test-hvm64-xl025-hpet-wrap.log
    xl create /opt/xtf/tests/xl025-hpet-wrap/test-hvm64-xl025-hpet-wrap.cfg
    for i in \$(seq 1 240); do
      if grep -qE 'SWEEP_DONE|Test result:|VCPU0_HUNG' /var/log/xen/console/guest-test-hvm64-xl025-hpet-wrap.log 2>/dev/null; then
        break
      fi
      sleep 1
    done
    echo '=== R43 GUEST LOG ==='
    cat /var/log/xen/console/guest-test-hvm64-xl025-hpet-wrap.log
    echo '=== R43 DEBUG-KEYS c ==='
    xl dmesg -c >/dev/null; xl debug-keys c; sleep 0.3; xl dmesg | grep -E '==cpu|C1:|C2:|C0:'
  " < /dev/null >> "$log" 2>&1
  cp "/srv/qubes-lab/xenlab/run/$name/serial.log" "$R/logs/$name.serial.log"
  xenlab stop "$name" >> "$log" 2>&1
  echo "DONE_XL-025-v020-r43_FINISHED"
}

run_r44 XL-025-v020-r44-2 "$R/logs/V-020-01-r44-run2.log" &
P1=$!
run_r44 XL-025-v020-r44-3 "$R/logs/V-020-01-r44-run3.log" &
P2=$!
run_r43 &
P3=$!
wait $P1 $P2 $P3
echo "ALL_V020_BATCH_DONE"
