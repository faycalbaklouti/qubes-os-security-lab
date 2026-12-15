#!/bin/bash
# usage: sshot_run.sh <inst> <port> <xentag> <pv64|hvm64> <outdir>
set -uo pipefail
LANE=/srv/qubes-lab/runs/XEN-KITS-PUBLIC
VM="$LANE/vm"
inst=$1; PORT=$2; tag=$3; env=$4; P=$5
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -p $PORT root@127.0.0.1"
LOG="$P/$inst-dom0.log"
echo "host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run) xen_build=$tag xen_gz_sha256=$(sha256sum "$LANE/builds/$tag/xen.gz" | cut -c1-16) guest_env=$env" > "$LOG"
"$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot" >> "$LOG" 2>&1 || { echo BOOTFAIL >> "$LOG"; exit 1; }
QPID=$(cat "$VM/runs/$inst/qemu.pid")
tar -C "$LANE/xtf" -cf - tests/xkp-sshot-far tests/selftest | $SSH "mkdir -p /root/e2e/xtf && tar -C /root/e2e/xtf -xf -"
$SSH "ENVN=$env bash -s" >> "$LOG" 2>&1 << "DOM0"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_changeset|xen_commandline|cc_compiler|cpu_mhz"
sed -E "s|/srv/qubes-lab/runs/[^\"]*/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xkp-sshot-far/test-$ENVN-xkp-sshot-far.cfg > /tmp/far.cfg
echo 'cpus = "1"' >> /tmp/far.cfg
sed -E "s|/srv/qubes-lab/runs/[^\"]*/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/selftest/test-pv64-selftest.cfg > /tmp/st.cfg
echo 'cpus = "1"' >> /tmp/st.cfg
echo "--- xl create far.cfg (guest pinned to host CPU 1) ---"
xl create /tmp/far.cfg
nohup sh -c "xl console test-$ENVN-xkp-sshot-far > /root/far-console.log 2>&1" </dev/null >/dev/null 2>&1 &
sleep 6
echo "--- guest console after 6 s ---"
tr -d "\r" < /root/far-console.log | tail -n 8
xl vcpu-list
DOM0
echo "--- host: CPU use of the outer VM's vCPU threads, 5 s after the guest blocked ---" >> "$LOG"
top -H -b -n 1 -p "$QPID" 2>/dev/null | grep -E "CPU [0-9]+/KVM" | awk '{print $NF, $(NF-1), "cpu%=" $9}' >> "$LOG"
echo "--- second guest pinned to host CPU 1: XTF pv64 selftest, 40 s limit ---" >> "$LOG"
timeout 60 $SSH "timeout 40 xl create -c /tmp/st.cfg </dev/null; echo \"[selftest exit=\$?]\"" >> "$LOG" 2>&1
echo "[ssh exit=$?]" >> "$LOG"
timeout 30 $SSH "xl vcpu-list; xl debug-keys a; sleep 1; xl dmesg | tr -d '\r' | grep -A7 'CPU01:' | head -n 12" >> "$LOG" 2>&1
echo "--- host: CPU use of the outer VM's vCPU threads at the end ---" >> "$LOG"
top -H -b -n 1 -p "$QPID" 2>/dev/null | grep -E "CPU [0-9]+/KVM" | awk '{print $NF, $(NF-1), "cpu%=" $9}' >> "$LOG"
timeout 20 $SSH "dmesg | grep -iE 'soft lockup|rcu.*stall|hung' | tail -n 5" >> "$LOG" 2>&1
cp "$VM/runs/$inst/serial.log" "$P/$inst-serial.log"
"$LANE/scripts/vm_ctl.sh" stop "$inst"
echo DONE >> "$LOG"
