#!/bin/bash
set -euo pipefail
OUT=/srv/qubes-lab/runs/completion-20261212/XEN-DEVEL-GATES2-20261222
KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
SSH_OPTS=(-n -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5)

run_one() {
    local tag=$1 build=$2 port=$3 extra_devs=$4 outlog=$5
    local work="/var/tmp/GATES2-n4-$tag"
    rm -rf "$work" && mkdir -p "$work"
    qemu-img create -q -f qcow2 -F qcow2 -b /srv/qubes-lab/xenlab/images/xen44.qcow2 "$work/disk.qcow2"
    printf "set xenlab_default=xen-%s\nset xenlab_xen_args='iommu=debug,intremap=on'\n" "$build" > "$work/xenlab.cfg"
    mkfs.vfat -n XENLABCFG -C "$work/cfg.img" 1024 > /dev/null
    mcopy -i "$work/cfg.img" "$work/xenlab.cfg" ::xenlab.cfg

    echo "=== N4 RUN: tag=$tag build=$build ===" | tee "$outlog"
    # shellcheck disable=SC2086
    qemu-system-x86_64 -name "xenlab-GATES2-n4-$tag,process=xenlab-GATES2-n4-$tag" \
        -machine q35,accel=kvm,kernel-irqchip=split,mem-merge=off -global ICH9-LPC.noreboot=true \
        -cpu host,+invtsc -smp 4 -m 8192 -mem-prealloc \
        -device amd-iommu,intremap=on \
        $extra_devs \
        -drive file="$work/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
        -drive file="$work/cfg.img",format=raw,if=virtio,readonly=on \
        -netdev user,id=n0,hostfwd=tcp:127.0.0.1:$port-:22 -device virtio-net-pci,netdev=n0 \
        -chardev "socket,id=ser0,path=$work/serial.sock,server=on,wait=off,logfile=$work/serial.log" \
        -serial chardev:ser0 -display none -pidfile "$work/qemu.pid" -daemonize

    local ssh_ok=0
    for i in $(seq 1 45); do
        if ssh "${SSH_OPTS[@]}" -p "$port" <email> true 2>/dev/null; then
            ssh_ok=1
            break
        fi
        if [ -f "$work/serial.log" ] && grep -aqE 'Panic on CPU|FATAL PAGE FAULT|BUG at|Assertion' "$work/serial.log"; then
            echo "Detected Xen crash/panic in serial.log after ${i}s" | tee -a "$outlog"
            sleep 2
            break
        fi
        sleep 1
    done
    echo "SSH_OK=$ssh_ok" | tee -a "$outlog"

    if [ "$ssh_ok" = 1 ]; then
        ssh "${SSH_OPTS[@]}" -p "$port" <email> '
        echo "hostname: $(hostname)"
        echo "dom0_boot_id: $(cat /proc/sys/kernel/random/boot_id)"
        echo "dom0_ksm_run: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo N/A)"
        xl info | grep -E "^(host|xen_version|virt_caps|xen_commandline)"
        echo "=== lspci -tv ==="
        lspci -tv
        echo "=== AMD-Vi boot lines ==="
        xl dmesg | grep -iE "AMD-Vi: (Using IVHD|IOMMU 0 Enabled|IVHD Device Entry|Dev_Id Range)" | head -n 40
        echo "=== xl debug-keys V (AMD-Vi intremap tables) ==="
        xl dmesg -c >/dev/null
        xl debug-keys V
        sleep 0.3
        xl dmesg | head -n 80
        echo "=== lspci -vvv for 00:06.0 (normal control) ==="
        lspci -vvv -s 00:06.0 | grep -E "SCSI|Ethernet|MSI|Capabilities|Kernel driver"
        ' | tee -a "$outlog"
    else
        echo "=== VERBATIM SERIAL.LOG ===" | tee -a "$outlog"
        tr -d '\r' < "$work/serial.log" | tee -a "$outlog"
    fi

    local pid
    pid=$(cat "$work/qemu.pid" 2>/dev/null || true)
    [ -n "$pid" ] && kill "$pid" 2>/dev/null || true
    for _ in $(seq 1 10); do
        [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null || break
        sleep 0.5
    done
    [ -n "$pid" ] && kill -9 "$pid" 2>/dev/null || true
    rm -rf "$work"
}

# (a) Release build (debug=n) with conventional PCI device (virtio-scsi-pci,disable-modern=on -> conventional PCI, no PCIe cap!) behind pcie-pci-bridge
run_one "rel-convpci" "release" 22483 \
    "-device pcie-pci-bridge,id=br0,bus=pcie.0,addr=05.0 -device virtio-scsi-pci,id=n4conv,disable-modern=on,bus=br0,addr=01.0" \
    "$OUT/logs/N4-amdiommu-release-convpci.log"

# (b) Normal-use control: same amd-iommu,intremap=on, with virtio-scsi-pci directly on pcie.0 (bdf == req_id, no alias)
run_one "ctrl-noalias" "debug" 22484 \
    "-device virtio-scsi-pci,id=n4ctrl,bus=pcie.0,addr=06.0" \
    "$OUT/logs/N4-amdiommu-control.log"
