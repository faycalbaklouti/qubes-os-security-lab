#!/bin/bash
set -euo pipefail

IMAGE=${1:?usage: passive_normal_check.sh xen44|xen43}
WORK=/srv/qubes-lab/tmp-XL-051
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8
echo "outer_hostname=$(hostname)"
echo "outer_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "outer_ksm_run=$(cat /sys/kernel/mm/ksm/run)"

mkdir -p "$WORK"
cleanup_vm() {
    if [ -f "$WORK/qemu.pid" ]; then
        pid=$(cat "$WORK/qemu.pid" 2>/dev/null || true)
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            kill "$pid" 2>/dev/null || true
            sleep 2
            kill -9 "$pid" 2>/dev/null || true
        fi
    fi
    rm -rf "$WORK"
}
trap cleanup_vm EXIT

PORT=""
for p in $(seq 22550 22599); do
    if [ -z "$(ss -Htln "sport = :$p")" ]; then
        PORT=$p
        break
    fi
done
[ -n "$PORT" ]

BASE="/srv/qubes-lab/xenlab/images/${IMAGE}.qcow2"
qemu-img create -q -f qcow2 -F qcow2 -b "$BASE" "$WORK/disk.qcow2"
printf "set xenlab_default=xen-release\nset xenlab_xen_args='iommu=force,no-intremap'\n" > "$WORK/xenlab.cfg"
mkfs.vfat -n XENLABCFG -C "$WORK/cfg.img" 1024 >/dev/null
mcopy -i "$WORK/cfg.img" "$WORK/xenlab.cfg" ::xenlab.cfg

qemu-system-x86_64 \
    -name "XL-051-${IMAGE},process=XL-051-${IMAGE}" \
    -machine q35,accel=kvm,kernel-irqchip=split,mem-merge=off \
    -global ICH9-LPC.noreboot=true \
    -cpu host,+invtsc \
    -smp 4 -m 8192 -mem-prealloc \
    -device intel-iommu,intremap=off,caching-mode=on \
    -drive file="$WORK/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
    -drive file="$WORK/cfg.img",format=raw,if=virtio,readonly=on \
    -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:${PORT}-:22" \
    -device virtio-net-pci,netdev=n0 \
    -device pcie-root-port,id=rp1,slot=1,chassis=1 \
    -netdev user,id=pt0 \
    -device e1000e,netdev=pt0,bus=rp1,addr=0x0 \
    -chardev "socket,id=ser0,path=$WORK/serial.sock,server=on,wait=off,logfile=$WORK/serial.log" \
    -serial chardev:ser0 \
    -qmp "unix:$WORK/qmp.sock,server=on,wait=off" \
    -display none \
    -pidfile "$WORK/qemu.pid" \
    -daemonize

KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
SSH_OPTS="-i $KEY -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5"

for i in $(seq 1 60); do
    if ssh $SSH_OPTS -p "$PORT" <email> "true" </dev/null 2>/dev/null; then
        echo "dom0_ssh_ready_secs=$i"
        break
    fi
    sleep 1
done

scp $SSH_OPTS -P "$PORT" "$SCRIPT_DIR/icmp_ping_once.c" <email>:/root/icmp_ping_once.c

ssh $SSH_OPTS -p "$PORT" <email> bash -s <<'DOM0'
set -euo pipefail
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
uname -a
xl info
echo "=== xl dmesg IOMMU/VT-d ==="
xl dmesg | grep -iE "Xen version|Command line|Intel VT-d|I/O virtual|Interrupt remapping|Posted Interrupt|d0 has maximum"
echo "=== lspci -nn ==="
lspci -nn
echo "=== XTF normal-use baseline ==="
/opt/xtf/xtf-runner --results-mode=logfile test-pv64-example test-hvm64-example

gcc -static -O2 -Wall -Wextra -Werror -o /root/icmp_ping_once /root/icmp_ping_once.c
mkdir -p /tmp/ovl/usr/bin
cp /root/icmp_ping_once /tmp/ovl/usr/bin/icmp_ping_once
chmod 755 /tmp/ovl/usr/bin/icmp_ping_once
xz -dc /lib/modules/$(uname -r)/kernel/drivers/net/ethernet/intel/e1000e/e1000e.ko.xz > /tmp/ovl/e1000e.ko

cat > /tmp/ovl/init <<'INIT'
#!/bin/sh
mkdir -p /proc /sys /dev
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev 2>/dev/null || true
exec >/dev/ttyS0 2>&1
insmod /e1000e.ko IntMode=2
sleep 1
IFACE=""
for d in /sys/class/net/*; do
    n=${d##*/}
    [ "$n" = "lo" ] && continue
    [ "$n" = "*" ] && continue
    IFACE="$n"
    break
done
/usr/bin/icmp_ping_once "$IFACE"
grep -E "CPU0|PCI-MSIX" /proc/interrupts || true
echo "NORMAL_HVM_DONE"
while true; do sleep 10; done
INIT
chmod 755 /tmp/ovl/init

(cd /tmp/ovl && find . | cpio -o -H newc --quiet | gzip -1 > /root/ovl.cpio.gz)
INITRD=$(ls /boot/initrd.img-* | sort -V | tail -n 1)
KERNEL=$(ls /boot/vmlinuz-* | sort -V | tail -n 1)
cat "$INITRD" /root/ovl.cpio.gz > /root/normal-initrd.img

modprobe xen-pciback
xl pci-assignable-add 01:00.0

cat > /root/normal-hvm.cfg <<EOF
name = "normal-hvm"
type = "hvm"
memory = 512
vcpus = 2
kernel = "$KERNEL"
ramdisk = "/root/normal-initrd.img"
cmdline = "console=ttyS0 earlyprintk=serial,ttyS0,115200 e1000e.IntMode=2"
serial = "file:/root/normal-hvm.log"
pci = [ '01:00.0' ]
EOF

xl create /root/normal-hvm.cfg
DOMID=$(xl domid normal-hvm)
for i in $(seq 1 40); do
    if grep -q "NORMAL_HVM_DONE" /root/normal-hvm.log 2>/dev/null; then
        break
    fi
    sleep 1
done

echo "=== normal-hvm guest MSI-X and single ICMP check ==="
tail -n 15 /root/normal-hvm.log

xl dmesg -c >/dev/null
xl debug-keys i
sleep 1
echo "=== Xen PCI-MSI/-X binding for d${DOMID} ==="
xl dmesg | grep -E "PCI-MSI/-X.*d${DOMID}:"

xl pci-detach "$DOMID" 01:00.0
echo "NORMAL_PCI_DETACH_OK domid=$DOMID"
xl destroy "$DOMID"
echo "NORMAL_HVM_DESTROY_OK"
DOM0
