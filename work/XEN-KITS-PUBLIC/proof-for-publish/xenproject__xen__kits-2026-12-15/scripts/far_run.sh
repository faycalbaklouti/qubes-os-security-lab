#!/bin/bash
# usage: far_run.sh <inst> <port> <xentag> <outdir>
set -uo pipefail
LANE=/srv/qubes-lab/runs/XEN-KITS-PUBLIC
VM="$LANE/vm"
inst=$1; PORT=$2; tag=$3; P=$4
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -p $PORT root@127.0.0.1"
LOG="$P/$inst-dom0.log"
echo "host=$(hostname -s) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run) xen_build=$tag xen_gz_sha256=$(sha256sum "$LANE/builds/$tag/xen.gz" | cut -c1-16) start=$(date -u +%FT%TZ)" > "$LOG"
"$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=1,verbose noreboot" >> "$LOG" 2>&1 || { echo BOOTFAIL >> "$LOG"; exit 1; }
QPID=$(cat "$VM/runs/$inst/qemu.pid")

thread_cpu() {
  python3 - "$QPID" << 'PY'
import os, sys, time
pid = sys.argv[1]
hz = os.sysconf("SC_CLK_TCK")
def snap():
    d = {}
    for tid in os.listdir(f"/proc/{pid}/task"):
        try:
            s = open(f"/proc/{pid}/task/{tid}/stat").read()
            comm = open(f"/proc/{pid}/task/{tid}/comm").read().strip()
        except OSError:
            continue
        f = s[s.rindex(")") + 2:].split()
        d[tid] = (comm, int(f[11]) + int(f[12]))
    return d
a = snap(); time.sleep(5); b = snap()
for tid, (comm, t) in sorted(b.items(), key=lambda x: x[1][0]):
    if "KVM" in comm:
        print(f"{comm}: {100 * (t - a.get(tid, (comm, t))[1]) / (5 * hz):.0f}% of one host CPU over 5 s")
PY
}

echo "--- boot log: timer mode ---" >> "$LOG"
grep -a -E "TSC deadline timer enabled|Using APIC driver" "$VM/runs/$inst/serial.log" >> "$LOG"
tar -C "$LANE/xtf" -cf - tests/xkp-sshot-far tests/selftest | $SSH "mkdir -p /root/e2e/xtf && tar -C /root/e2e/xtf -xf -"
$SSH "bash -s" >> "$LOG" 2>&1 << "DOM0"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_changeset|xen_commandline|cc_compiler|cpu_mhz|nr_cpus"
echo "--- pin dom0's vCPUs to host CPUs 0,2,3 ---"
xl vcpu-pin Domain-0 all 0,2-3
sleep 1
xl vcpu-list Domain-0
sed -E "s|/srv/qubes-lab/runs/[^\"]*/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xkp-sshot-far/test-pv64-xkp-sshot-far.cfg > /tmp/far.cfg
echo 'cpus = "1"' >> /tmp/far.cfg
sed -E "s|/srv/qubes-lab/runs/[^\"]*/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/selftest/test-pv64-selftest.cfg > /tmp/st.cfg
echo 'cpus = "1"' >> /tmp/st.cfg
echo "--- before: XTF pv64 selftest pinned to host CPU 1 (40 s limit) ---"
date -u +%T
timeout 40 xl create -c /tmp/st.cfg </dev/null | tr -d "\r" | tail -n 3
echo "[selftest-before exit=${PIPESTATUS[0]}]"
date -u +%T
echo "--- xl create far.cfg (guest pinned to host CPU 1) ---"
xl create /tmp/far.cfg
nohup sh -c "xl console test-pv64-xkp-sshot-far > /root/far-console.log 2>&1" </dev/null >/dev/null 2>&1 &
sleep 10
echo "--- guest console 10 s later ---"
tr -d "\r" < /root/far-console.log | tail -n 5
xl vcpu-list
DOM0
echo "--- outer host: CPU use of this VM's vCPU threads, 10 s after the timer was set ---" >> "$LOG"
thread_cpu >> "$LOG" 2>&1
echo "--- after: XTF pv64 selftest pinned to host CPU 1 (40 s limit) ---" >> "$LOG"
timeout 70 $SSH "date -u +%T; timeout 40 xl create -c /tmp/st.cfg </dev/null | tr -d '\r' | tail -n 3; echo \"[selftest-after exit=\${PIPESTATUS[0]}]\"; date -u +%T; xl list" >> "$LOG" 2>&1
echo "[ssh exit=$?]" >> "$LOG"
echo "--- Xen 'd' key: registers and stack of host CPU 1 ---" >> "$LOG"
timeout 40 $SSH "xl debug-keys d; sleep 2; xl dmesg | tr -d '\r' | awk '/CPU:    1/{f=1} f{print; n++} n>=45{exit}'" >> "$LOG" 2>&1
echo "[ssh exit=$?]" >> "$LOG"
echo "--- outer host: CPU use of this VM's vCPU threads at the end ---" >> "$LOG"
thread_cpu >> "$LOG" 2>&1
timeout 30 $SSH "xl destroy test-pv64-xkp-sshot-far; xl destroy test-pv64-selftest; xl list" >> "$LOG" 2>&1
sleep 2
cp "$VM/runs/$inst/serial.log" "$P/$inst-serial.log"
"$LANE/scripts/vm_ctl.sh" stop "$inst"
echo "DONE $(date -u +%FT%TZ)" >> "$LOG"
