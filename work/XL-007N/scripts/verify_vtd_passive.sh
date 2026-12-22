#!/bin/bash
# Benign passive Intel VT-d + MSI-X/INTx capability and XTF normal-use check
# on a throwaway read-only xen44.qcow2 overlay, plus linear objdump extraction.
# Does not execute PCI hotplug races or dying-domain dm_op races.
set -euo pipefail

OUT_LOG=${1:-/srv/qubes-lab/runs/completion-20261212/XL-007N/logs/xen44-vtd-passive-recheck.log}
BASE=/tmp/xl007n-vms
K=/srv/qubes-lab/xenlab
KEY=$K/keys/xenlab_ed25519
SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5)
D="$BASE/vtd-r44"

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 12
rm -rf "$BASE"
mkdir -p "$D"

cleanup() {
  if [ -f "$D/qemu.pid" ]; then
    pid=$(cat "$D/qemu.pid" 2>/dev/null || true)
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      kill "$pid" 2>/dev/null || true
      for _ in $(seq 1 20); do kill -0 "$pid" 2>/dev/null || break; sleep 0.5; done
      kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null || true
    fi
  fi
  rm -rf "$BASE"
}
trap cleanup EXIT

PORT=22561
while ss -tln | grep -q ":$PORT "; do PORT=$((PORT+1)); done

qemu-img create -q -f qcow2 -F qcow2 -b "$K/images/xen44.qcow2" "$D/disk.qcow2"
printf "set xenlab_default=xen-release\nset xenlab_xen_args='iommu=force,intremap,verbose'\n" > "$D/xenlab.cfg"
mkfs.vfat -n XENLABCFG -C "$D/cfg.img" 1024 >/dev/null
mcopy -i "$D/cfg.img" "$D/xenlab.cfg" ::xenlab.cfg

qemu-system-x86_64 -name "XL-007N-vtd-r44,process=XL-007N-vtd-r44" \
  -machine q35,accel=kvm,mem-merge=off,kernel-irqchip=split \
  -global ICH9-LPC.noreboot=true \
  -device intel-iommu,intremap=on,caching-mode=on \
  -cpu host,+invtsc -smp 4 -m 6144 -mem-prealloc \
  -drive file="$D/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
  -drive file="$D/cfg.img",format=raw,if=virtio,readonly=on \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:${PORT}-:22 \
  -device virtio-net-pci,netdev=n0 \
  -netdev user,id=ptnet,restrict=on \
  -device e1000e,netdev=ptnet,bus=pcie.0,addr=0x5 \
  -device edu,bus=pcie.0,addr=0x6 \
  -chardev "socket,id=ser0,path=$D/serial.sock,server=on,wait=off,logfile=$D/serial.log" \
  -serial chardev:ser0 \
  -display none -pidfile "$D/qemu.pid" -daemonize

t0=$SECONDS
until ssh "${SSH_OPTS[@]}" -p "$PORT" <email> "cat /proc/sys/kernel/random/boot_id" </dev/null >/dev/null 2>&1; do
  [ $((SECONDS - t0)) -lt 120 ] || exit 1
  sleep 1
done

ssh "${SSH_OPTS[@]}" -p "$PORT" <email> 'bash -s' <<'INNER' > "$OUT_LOG" 2>&1
set -euo pipefail
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
xl info
xl dmesg | grep -iE "Xen version|Command line|I/O virtualisation|VT-d|Interrupt remapping"
lspci -vvv -s 00:05.0
lspci -vvv -s 00:06.0
cd /opt/xtf && ./xtf-runner --results-mode=logfile test-hvm64-example test-pv64-example
INNER
