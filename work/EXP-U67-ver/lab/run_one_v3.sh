#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
name=$1
xengz=$2
test=$3
firmware=${4:-bios}
dom0_kernel=${DOM0_KERNEL:-$V/lab/vmlinuz}
initramfs=${INITRAMFS:-$V/lab/initramfs.cpio.gz}
s3=${S3:-off}
rdir=$V/runs/$name
rm -rf "$rdir"
mkdir -p "$rdir/iso/boot/grub"
cp "$xengz" "$rdir/iso/boot/xen.gz"
cp "$dom0_kernel" "$rdir/iso/boot/vmlinuz"
cp "$initramfs" "$rdir/iso/boot/initramfs.cpio.gz"
xenopts="console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all dom0_mem=min:512M dom0_mem=max:512M dom0_max_vcpus=2 ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096"
cat > "$rdir/iso/boot/grub/grub.cfg" <<EOF
set timeout=0
set default=0
menuentry "xen-dom0" {
    multiboot2 /boot/xen.gz $xenopts
    module2 /boot/vmlinuz console=hvc0 earlyprintk=xen rdinit=/init loglevel=5 u67test=$test
    module2 /boot/initramfs.cpio.gz
}
EOF
{
    echo "run=$name test=$test"
    echo "date_utc=$(date -u +%FT%TZ)"
    echo "l0_host=$(hostname) l0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
    echo "l0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
    echo "xen.gz sha256=$(sha256sum "$xengz" | cut -c1-64) path=$xengz"
    echo "vmlinuz sha256=$(sha256sum "$dom0_kernel" | cut -c1-64) path=$dom0_kernel"
    echo "initramfs sha256=$(sha256sum "$initramfs" | cut -c1-64) path=$initramfs"
    echo "qemu=$(qemu-system-x86_64 --version | head -1)"
    echo "xen_cmdline=$xenopts"
    echo "firmware=$firmware s3=$s3"
} > "$rdir/run-info.txt"
fwopts=""
if [ "$firmware" = uefi ]; then
    cp /usr/share/OVMF/OVMF_VARS_4M.fd "$rdir/OVMF_VARS_4M.fd"
    fwopts="-drive if=pflash,format=raw,unit=0,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd -drive if=pflash,format=raw,unit=1,file=$rdir/OVMF_VARS_4M.fd"
    [ "$s3" = off ] && fwopts="$fwopts -global ICH9-LPC.disable_s3=1"
    echo "ovmf_code sha256=$(sha256sum /usr/share/OVMF/OVMF_CODE_4M.fd | cut -c1-64)" >> "$rdir/run-info.txt"
fi
grub-mkrescue -o "$rdir/boot.iso" "$rdir/iso" > "$rdir/mkrescue.log" 2>&1
timeout 480 qemu-system-x86_64 \
    -machine q35,accel=kvm $fwopts \
    -cpu host \
    -smp 4 -m 3072M \
    -cdrom "$rdir/boot.iso" -boot d \
    -display none -monitor none -no-reboot \
    -serial "file:$rdir/serial.log" \
    > "$rdir/qemu.out" 2>&1
echo "qemu_exit=$?" >> "$rdir/run-info.txt"
echo "end_utc=$(date -u +%FT%TZ)" >> "$rdir/run-info.txt"
rm -f "$rdir/boot.iso" "$rdir/OVMF_VARS_4M.fd"
rm -rf "$rdir/iso"
tr -d '\r' < "$rdir/serial.log" > "$rdir/serial.txt"
cat "$rdir/run-info.txt"
grep -n -E "Xen version|e820|EFI RAM map|EXPVER|aligned whole-page|pass [12]|Test result|Success|FATAL|Faulting linear|CONTEXT|RIP:|cache_flush|Panic on CPU|\[error_code" "$rdir/serial.txt" | head -120
