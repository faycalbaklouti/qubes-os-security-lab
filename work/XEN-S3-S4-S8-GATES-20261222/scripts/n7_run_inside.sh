#!/bin/bash
set -eu
trap 'xl vcpu-pin 0 all all >/dev/null 2>&1 || true' EXIT

echo "=== N7 DOM0 INFO ==="
date -u
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E "xen_version|xen_scheduler|virt_caps|nr_cpus|cc_compiler"
xl dmesg | grep -E "Xen version|Command line|runqueues arrangement|Adding cpu" | head -n 12
echo ""

echo "=== 0. Initial sched_urgent_count ==="
xl dmesg -c >/dev/null
xl debug-keys r
sleep 0.2
xl dmesg | grep "urgent="
echo ""

echo "=== 1. Normal-use check A: test-pv64-example ==="
/opt/xtf/xtf-runner --results-mode=logfile test-pv64-example
xl dmesg -c >/dev/null
xl debug-keys r
sleep 0.2
xl dmesg | grep "urgent="
echo ""

echo "=== 2. Normal-use check B: test-pv64-n7-poll pinned to CPU 1 (no cross-rq migration) ==="
cp /opt/xtf/tests/n7-poll/test-pv64-n7-poll.cfg /tmp/n7-pinned.cfg
echo 'cpus = "1"' >> /tmp/n7-pinned.cfg
xl dmesg -c >/dev/null
xl create -F /tmp/n7-pinned.cfg
rm -f /tmp/n7-pinned.cfg
xl debug-keys r
sleep 0.2
xl dmesg | grep -E "N7_DIAG|urgent="
echo ""

echo "=== 3. Trigger run: unpinned test-pv64-n7-poll + overloaded-runqueue load shifting ==="
xl dmesg -c >/dev/null
python3 - <<'PY' &
import os, subprocess, threading, time

stop = threading.Event()
def burn(vcpu):
    os.sched_setaffinity(0, {vcpu})
    x = 0
    while not stop.is_set():
        x = (x + 1) & 0xffffffff

threads = [threading.Thread(target=burn, args=(i,)) for i in (1, 2, 3)]
for t in threads:
    t.start()

end = time.monotonic() + 3.5
pcpu = 0
while time.monotonic() < end:
    for v in (1, 2, 3):
        subprocess.run(["xl", "vcpu-pin", "0", str(v), str(pcpu)],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(0.12)
    pcpu = (pcpu + 1) % 4

stop.set()
for t in threads:
    t.join()
subprocess.run(["xl", "vcpu-pin", "0", "all", "all"],
               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
PY
LOADPID=$!

/opt/xtf/xtf-runner --results-mode=logfile test-pv64-n7-poll
wait "$LOADPID" || true
xl vcpu-pin 0 all all
sleep 0.3
echo "--- Active domains after test exit ---"
xl list
echo "--- Diagnostic N7_DIAG lines and final post-exit per-CPU sched_urgent_count ---"
xl debug-keys r
sleep 0.2
xl dmesg | grep -E "N7_DIAG|urgent="
