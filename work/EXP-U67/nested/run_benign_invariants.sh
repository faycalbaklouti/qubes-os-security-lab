#!/usr/bin/env bash
set -euo pipefail
cd /srv/qubes-lab/runs/completion-20261212/EXP-U67

echo "=== Check aws capacity before QEMU runs ==="
free -g; uptime
echo "=== LAB-HOST-UPDATE-20261217 SUMMARY ==="
head -n 30 /srv/qubes-lab/runs/completion-20261212/LAB-HOST-UPDATE-20261217/SUMMARY.md 2>&1 || true

run_direct_pv64() {
    local name="$1"
    local xengz="$2"
    local rdir="nested/run-${name}-directpv64"
    rm -rf "$rdir"
    mkdir -p "$rdir/iso/boot/grub"
    cp "$xengz" "$rdir/iso/boot/xen.gz"
    cp src/xtf/tests/exp-u67-invariants/test-pv64-exp-u67-invariants "$rdir/iso/boot/xtf-pv64"
    cat > "$rdir/iso/boot/grub/grub.cfg" << "EOF"
set timeout=0
set default=0
menuentry "xen-xtf" {
    multiboot2 /boot/xen.gz loglvl=info guest_loglvl=all noreboot console=com1 com1=115200,8n1 dom0_mem=256M,max:256M dom0_max_vcpus=2
    module2 /boot/xtf-pv64
}
EOF
    grub-mkrescue -o "$rdir/boot.iso" "$rdir/iso" > "$rdir/mkrescue.log" 2>&1
    timeout 35 qemu-system-x86_64 \
        -machine q35,accel=kvm,kernel-irqchip=split \
        -cpu host \
        -smp 2 -m 1536M \
        -cdrom "$rdir/boot.iso" -boot d \
        -nographic -no-reboot \
        -serial "file:$rdir/serial.log" \
        > "$rdir/qemu.out" 2>&1 || true
    rm -f "$rdir/boot.iso"
    rm -rf "$rdir/iso"
    echo "=== DIRECT PV64: $name ==="
    tr -d "\r" < "$rdir/serial.log" | grep -E "Xen version|XSA552|GNTTAB|PV64|Test result|Fail:|Panic|FATAL|Entering ACPI|Halting" || tail -n 30 "$rdir/serial.log"
}

run_dom0_419() {
    local name="$1"
    local xengz="$2"
    local rdir="nested/run-${name}"
    rm -rf "$rdir"
    mkdir -p "$rdir/iso/boot/grub"
    cp "$xengz" "$rdir/iso/boot/xen.gz"
    cp dom0-bundle/vmlinuz "$rdir/iso/boot/vmlinuz"
    cp nested/initramfs.cpio.gz "$rdir/iso/boot/initramfs.cpio.gz"
    cat > "$rdir/iso/boot/grub/grub.cfg" << "EOF"
set timeout=0
set default=0
menuentry "xen-dom0" {
    multiboot2 /boot/xen.gz loglvl=info guest_loglvl=all noreboot console=com1 com1=115200,8n1 dom0_mem=512M,max:512M dom0_max_vcpus=2 iommu=force,verbose
    module2 /boot/vmlinuz console=hvc0 earlyprintk=xen rdinit=/init loglevel=5
    module2 /boot/initramfs.cpio.gz
}
EOF
    grub-mkrescue -o "$rdir/boot.iso" "$rdir/iso" > "$rdir/mkrescue.log" 2>&1
    timeout 55 qemu-system-x86_64 \
        -machine q35,accel=kvm,kernel-irqchip=split \
        -device intel-iommu,intremap=on,caching-mode=on \
        -device edu \
        -cpu host \
        -smp 2 -m 1536M \
        -cdrom "$rdir/boot.iso" -boot d \
        -nographic -no-reboot \
        -serial "file:$rdir/serial.log" \
        > "$rdir/qemu.out" 2>&1 || true
    rm -f "$rdir/boot.iso"
    rm -rf "$rdir/iso"
    echo "=== FULL DOM0: $name ==="
    tr -d "\r" < "$rdir/serial.log" | grep -E "Xen version|virt_caps|=== RUN|XSA552|GNTTAB|PV64|Test result|U67-TEST-DONE|U67-DOM0|Panic|FATAL" || tail -n 30 "$rdir/serial.log"
}

run_dom0_419 "4.19.6-9-debug" "builds/xen-4.19.6-9-debug/xen.gz"
run_direct_pv64 "stable-4.22-release" "builds/xen-stable-4.22-release/xen.gz"
run_direct_pv64 "staging-release" "builds/xen-staging-release/xen.gz"
run_direct_pv64 "4.19.6-9-release" "builds/xen-4.19.6-9-release/xen.gz"
