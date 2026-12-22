#!/bin/bash
set -euo pipefail

IMG="$1"
PORT="$2"
L=/srv/qubes-lab/runs/completion-20261212/XEN-S3-S6-S7-GATES-20261222
K=/srv/qubes-lab/xenlab
BASE="$K/images/${IMG}.qcow2"
KEY="$K/keys/xenlab_ed25519"
WORKDIR="$L/vm-tmp/S3S6S7-${IMG}-noapicv"
SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5)

cleanup() {
  if [ -f "$WORKDIR/qemu.pid" ]; then
    pid=$(cat "$WORKDIR/qemu.pid" 2>/dev/null || true)
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      kill "$pid" 2>/dev/null || true
      for _ in $(seq 1 20); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.5
      done
      kill -9 "$pid" 2>/dev/null || true
    fi
  fi
  rm -rf "$WORKDIR"
}
trap cleanup EXIT

rm -rf "$WORKDIR"
mkdir -p "$WORKDIR"

qemu-img create -q -f qcow2 -F qcow2 -b "$BASE" "$WORKDIR/disk.qcow2"
printf "set xenlab_default=xen-release\nset xenlab_xen_args=''\n" > "$WORKDIR/xenlab.cfg"
mkfs.vfat -n XENLABCFG -C "$WORKDIR/cfg.img" 1024 > /dev/null
mcopy -i "$WORKDIR/cfg.img" "$WORKDIR/xenlab.cfg" ::xenlab.cfg

echo "=== Booting unmodified ${IMG} release with -cpu host,+invtsc,-vmx-apicv-xapic,-vmx-apicv-register,-vmx-apicv-vid,-vmx-apicv-x2apic (mem-merge=off, host_ksm=$(cat /sys/kernel/mm/ksm/run)) ==="
qemu-system-x86_64 -name "xenlab-S3S6S7-${IMG}-noapicv,process=xenlab-S3S6S7-${IMG}-noapicv" \
  -machine q35,accel=kvm,mem-merge=off -global ICH9-LPC.noreboot=true \
  -cpu host,+invtsc,-vmx-apicv-xapic,-vmx-apicv-register,-vmx-apicv-vid,-vmx-apicv-x2apic -smp 4 -m 8192 -mem-prealloc \
  -drive file="$WORKDIR/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
  -drive file="$WORKDIR/cfg.img",format=raw,if=virtio,readonly=on \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:${PORT}-:22 -device virtio-net-pci,netdev=n0 \
  -chardev "socket,id=ser0,path=$WORKDIR/serial.sock,server=on,wait=off,logfile=$WORKDIR/serial.log" \
  -serial chardev:ser0 -qmp unix:"$WORKDIR/qmp.sock",server=on,wait=off \
  -display none -pidfile "$WORKDIR/qemu.pid" -daemonize

for i in $(seq 1 120); do
  if ssh "${SSH_OPTS[@]}" -p "$PORT" <email> true 2>/dev/null; then
    echo "SSH ready after ${i}s"
    break
  fi
  sleep 1
done

scp -r "${SSH_OPTS[@]}" -P "$PORT" "$L/scripts/s3-compat-xchg" "$L/scripts/s3-vlapic-warn" "<email>:/opt/xtf/tests/"

ssh "${SSH_OPTS[@]}" -p "$PORT" <email> bash -s << 'DOM0_EOF'
set -euo pipefail
echo "dom0_hostname=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo NA)"
xl info | grep -E "xen_version|xen_caps|xen_commandline|build_id"
echo "--- Complete L1 VMX features ---"
xl dmesg | grep -A 16 "VMX: Supported advanced features" || true
if xl dmesg | grep -q "APIC MMIO access virtualisation"; then
  echo "ERROR: APIC MMIO access virtualisation still present"
  exit 1
else
  echo "CONFIRMED_NO_APIC_MMIO_ACCESS_VIRT"
fi

make -C /opt/xtf -j4 TESTS="/opt/xtf/tests/s3-compat-xchg /opt/xtf/tests/s3-vlapic-warn" >/dev/null

echo "--- Normal-use controls ---"
(cd /opt/xtf && ./xtf-runner --results-mode=logfile test-hvm64-example)
(cd /opt/xtf && ./xtf-runner --results-mode=logfile test-hvm32pae-example)
(cd /opt/xtf && ./xtf-runner --results-mode=logfile test-pv32pae-example) || echo "pv32pae_example_rc=$?"

echo "--- S3(a) vlapic_ipi WARN: Run 1 (xenlab default loglvl=all/all guest_loglvl=all/all) ---"
b_warn=$(xl dmesg | grep -c "Xen WARN at" || true)
bh_warn=$(grep -c "Xen WARN at" /var/log/xen/console/hypervisor.log || true)
bh_lines=$(wc -l < /var/log/xen/console/hypervisor.log)
bh_bytes=$(stat -c %s /var/log/xen/console/hypervisor.log)
echo "before: xl_dmesg_warn=$b_warn hypervisor_log_warn=$bh_warn hypervisor_log_lines=$bh_lines hypervisor_log_bytes=$bh_bytes"
(cd /opt/xtf && ./xtf-runner --results-mode=logfile test-hvm64-s3-vlapic-warn)
sleep 1
a_warn=$(xl dmesg | grep -c "Xen WARN at" || true)
ah_warn=$(grep -c "Xen WARN at" /var/log/xen/console/hypervisor.log || true)
ah_lines=$(wc -l < /var/log/xen/console/hypervisor.log)
ah_bytes=$(stat -c %s /var/log/xen/console/hypervisor.log)
echo "after: xl_dmesg_warn=$a_warn hypervisor_log_warn=$ah_warn (delta=$((ah_warn-bh_warn))) hypervisor_log_lines=$ah_lines (delta=$((ah_lines-bh_lines))) hypervisor_log_bytes=$ah_bytes (delta=$((ah_bytes-bh_bytes)))"

echo "--- Sample single WARN block from xl dmesg ---"
xl dmesg | awk '/Xen WARN at/{c++; if(c==1) p=1; else if(c==2) exit} p{print}'

echo "--- S3(a) vlapic_ipi WARN: Run 2 (production NDEBUG release defaults loglvl=info/info guest_loglvl=none/warning) ---"
xl set-parameters "loglvl=info/info guest_loglvl=none/warning"
echo "active: loglvl=$(xenhypfs cat /params/loglvl) guest_loglvl=$(xenhypfs cat /params/guest_loglvl)"
bh_warn=$(grep -c "Xen WARN at" /var/log/xen/console/hypervisor.log || true)
bh_lines=$(wc -l < /var/log/xen/console/hypervisor.log)
bh_bytes=$(stat -c %s /var/log/xen/console/hypervisor.log)
echo "before: hypervisor_log_warn=$bh_warn hypervisor_log_lines=$bh_lines hypervisor_log_bytes=$bh_bytes"
(cd /opt/xtf && ./xtf-runner --results-mode=logfile test-hvm64-s3-vlapic-warn)
sleep 1
ah_warn=$(grep -c "Xen WARN at" /var/log/xen/console/hypervisor.log || true)
ah_lines=$(wc -l < /var/log/xen/console/hypervisor.log)
ah_bytes=$(stat -c %s /var/log/xen/console/hypervisor.log)
echo "after: hypervisor_log_warn=$ah_warn (delta=$((ah_warn-bh_warn))) hypervisor_log_lines=$ah_lines (delta=$((ah_lines-bh_lines))) hypervisor_log_bytes=$ah_bytes (delta=$((ah_bytes-bh_bytes)))"

echo "--- S3(b) compat XENMEM_exchange under production release defaults (loglvl=info/info guest_loglvl=none/warning) ---"
bh_xchg=$(grep -c "Cannot translate compatibility mode XENMEM_exchange" /var/log/xen/console/hypervisor.log || true)
echo "before: hypervisor_log_xchg=$bh_xchg"
(cd /opt/xtf && ./xtf-runner --results-mode=logfile test-hvm32pae-s3-compat-xchg)
sleep 1
ah_xchg=$(grep -c "Cannot translate compatibility mode XENMEM_exchange" /var/log/xen/console/hypervisor.log || true)
echo "after: hypervisor_log_xchg=$ah_xchg (delta=$((ah_xchg-bh_xchg)))"
xl dmesg | grep "Cannot translate compatibility mode XENMEM_exchange" | tail -n 3 || true

echo "--- S3(a) workaround check: loglvl=warning/info guest_loglvl=none/warning ---"
xl set-parameters "loglvl=warning/info guest_loglvl=none/warning"
echo "active: loglvl=$(xenhypfs cat /params/loglvl) guest_loglvl=$(xenhypfs cat /params/guest_loglvl)"
bh_warn=$(grep -c "Xen WARN at" /var/log/xen/console/hypervisor.log || true)
bh_lines=$(wc -l < /var/log/xen/console/hypervisor.log)
echo "before: hypervisor_log_warn=$bh_warn hypervisor_log_lines=$bh_lines"
(cd /opt/xtf && ./xtf-runner --results-mode=logfile test-hvm64-s3-vlapic-warn)
sleep 1
ah_warn=$(grep -c "Xen WARN at" /var/log/xen/console/hypervisor.log || true)
ah_lines=$(wc -l < /var/log/xen/console/hypervisor.log)
echo "after: hypervisor_log_warn=$ah_warn (delta=$((ah_warn-bh_warn))) hypervisor_log_lines=$ah_lines (delta=$((ah_lines-bh_lines)))"
DOM0_EOF

cp "$WORKDIR/serial.log" "$L/logs/S3-serial-${IMG}-noapicv.log"
echo "=== DONE ${IMG}-noapicv ==="
