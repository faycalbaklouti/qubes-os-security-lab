#!/bin/bash
set -euo pipefail
B=/srv/qubes-lab/runs/exp-u39-ver
VM="$B/vm"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) start=$(date -u +%FT%TZ)"

[ -f "$VM/base-dom0.qcow2" ] || cp /srv/qubes-lab/runs/completion-20261212/XK-e2e/vm/base-dom0.qcow2 "$VM/base-dom0.qcow2"
sha256sum "$VM/base-dom0.qcow2" | cut -c1-16

if [ ! -d "$B/xtf/.git" ]; then
  git clone -q https://xenbits.xen.org/git-http/xtf.git "$B/xtf"
fi
git -C "$B/xtf" log -1 --format='xtf %H %cd'
for t in u39-dmprobe:pv64 u39-c10-guest:hvm64; do
  name=${t%%:*}; env=${t##*:}
  mkdir -p "$B/xtf/tests/$name"
  cp "$B/src/probe/$name-main.c" "$B/xtf/tests/$name/main.c"
  printf 'include $(ROOT)/build/common.mk\n\nNAME      := %s\nCATEGORY  := utility\nTEST-ENVS := %s\n\nobj-perenv += main.o\n\ninclude $(ROOT)/build/gen.mk\n' "$name" "$env" > "$B/xtf/tests/$name/Makefile"
done
make -C "$B/xtf" -j8 > "$B/logs/xtf-build.log" 2>&1
ls -la "$B/xtf/tests/u39-dmprobe/test-pv64-u39-dmprobe" "$B/xtf/tests/u39-c10-guest/test-hvm64-u39-c10-guest" "$B/xtf/tests/selftest/test-hvm64-selftest"

rm -f "$VM/base-dom0-419.qcow2"
qemu-img create -f qcow2 -b "$VM/base-dom0.qcow2" -F qcow2 "$VM/base-dom0-419.qcow2" >/dev/null
RDIR="$B/runs/bake419"
rm -rf "$RDIR"; mkdir -p "$RDIR/bootdir"
cp "$B/builds/stock-dbg/xen.gz" "$RDIR/bootdir/xen.gz"
cat > "$RDIR/bootdir/xen_boot.cfg" <<EOF
set xen_cmdline="dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot"
set dom0_extra=""
EOF
truncate -s 8M "$RDIR/xenboot.img"
/sbin/mke2fs -q -t ext2 -L XENBOOT -d "$RDIR/bootdir" "$RDIR/xenboot.img"
qemu-system-x86_64 -name expu39v-bake419 -smp 4 -m 4096 \
  -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx,+invtsc \
  -device intel-iommu,intremap=on,caching-mode=on,snoop-control=on \
  -netdev user,id=ptnet,restrict=on -device e1000e,netdev=ptnet,bus=pcie.0,addr=0x4 \
  -device nec-usb-xhci,id=ptxhci,bus=pcie.0,addr=0x5 \
  -device ich9-ahci,id=ptahci,bus=pcie.0,addr=0x6 \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:24319-:22 -device virtio-net-pci,netdev=n0,bus=pcie.0,addr=0x2 \
  -drive file="$VM/base-dom0-419.qcow2",if=virtio,cache=writeback \
  -drive file="$RDIR/xenboot.img",if=virtio,format=raw,readonly=on \
  -display none -no-reboot -serial file:"$RDIR/serial.log" \
  -pidfile "$RDIR/qemu.pid" -daemonize </dev/null >/dev/null 2>&1
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=3 -p 24319 root@127.0.0.1"
for i in $(seq 1 120); do
  timeout 5 $SSH -n true 2>/dev/null && { echo "bake VM ssh ready t=$((i*2))s"; break; }
  sleep 2
done
$SSH 'pkill -x xenstored || true; pkill -x xenconsoled || true; sleep 1; rm -rf /tmp/d419 && mkdir -p /tmp/d419 && tar -xzf - -C /tmp/d419 && rm -rf /tmp/d419/usr/lib/pkgconfig && cp -af /tmp/d419/usr/. /usr/ && rm -rf /tmp/d419 && echo /usr/lib > /etc/ld.so.conf.d/xen419.conf && ldconfig && echo installed' < "$B/builds/dist-419.tar.gz"
scp -q -i "$VM/vmkey" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P 24319 "$B/src/prep-dom0.sh" root@127.0.0.1:/root/prep-dom0.sh
$SSH -n 'bash /root/prep-dom0.sh' 2>&1 | tee "$B/logs/prep-dom0.log"
$SSH -n 'sync; nohup sh -c "sleep 1; poweroff" </dev/null >/dev/null 2>&1 &' || true
for i in $(seq 1 60); do
  kill -0 "$(cat "$RDIR/qemu.pid")" 2>/dev/null || { echo "bake VM powered off t=${i}s"; break; }
  sleep 1
done
kill -9 "$(cat "$RDIR/qemu.pid")" 2>/dev/null || true
rm -rf "$RDIR"
ls -la "$VM"
echo SETUP_DONE
