#!/bin/sh
# usage: bochs-xdom-run.sh <stock|fixed|reverted|r44dev> <fred 0|1> <time limit in seconds>
set -u
D=${D:-$(pwd)}
arm=$1 fred=$2 limit=$3
R=$D/runs/xdom-$arm-fred$fred
rm -rf "$R"
mkdir -p "$R/iso/boot/grub"
cp "$D/arms/xen-4.22.0-$arm.gz" "$R/iso/boot/xen.gz"
cp "$D/xdom/vmlinuz" "$R/iso/boot/vmlinuz"
cp "$D/xdom/initramfs.cpio.gz" "$R/iso/boot/initrd.gz"
xcmd="loglvl=all guest_loglvl=all noreboot console_timestamps=boot console=com1 com1=115200,8n1 fred=$fred bootscrub=0 dom0_mem=320M,max:320M dom0_max_vcpus=1 iommu=0 watchdog=0"
kcmd="console=hvc0 earlyprintk=xen rdinit=/init loglevel=5 mitigations=off"
cat >"$R/iso/boot/grub/grub.cfg" <<EOF
set timeout=0
set default=0
serial --unit=0 --speed=115200
terminal_input serial
terminal_output serial
menuentry "xen $arm two domains fred=$fred" {
    insmod gzio
    insmod multiboot2
    multiboot2 /boot/xen.gz $xcmd
    module2 /boot/vmlinuz $kcmd
    module2 /boot/initrd.gz
}
EOF
grub-mkrescue -o "$R/boot.iso" "$R/iso" >"$R/mkrescue.log" 2>&1 || { tail -3 "$R/mkrescue.log"; echo "RUN-FAILED mkrescue"; exit 1; }
B=$D/inst/share/bochs
cat >"$R/bochsrc" <<EOF
megs: 1024
cpu: model=wildcat_lake, count=1, ips=100000000, reset_on_triple_fault=0
romimage: file=$B/BIOS-bochs-latest, options=fastboot
vgaromimage: file=$B/VGABIOS-lgpl-latest.bin
pci: enabled=1, chipset=i440fx
ata0-master: type=cdrom, path=$R/boot.iso, status=inserted
boot: cdrom
com1: enabled=1, mode=file, dev=$R/serial.log
display_library: nogui
log: $R/bochs.log
panic: action=fatal
error: action=report
info: action=report
debug: action=ignore
clock: sync=none, time0=1
EOF
{
    echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
    echo "bochs $(git -C "$D/Bochs" log -1 --format=%H 2>/dev/null) model wildcat_lake"
    for f in xen.gz vmlinuz initrd.gz; do echo "$f sha256 $(sha256sum "$R/iso/boot/$f" | cut -d' ' -f1)"; done
    echo "xen cmdline $xcmd"
    echo "dom0 cmdline $kcmd"
    echo "start $(date -u +%FT%TZ)"
} >"$R/meta.txt"
cd "$R"
nice -n 10 "$D/inst/bin/bochs" -q -f bochsrc >bochs.out 2>&1 &
pid=$!
t=0
while kill -0 $pid 2>/dev/null && [ $t -lt "$limit" ]; do
    if grep -q -E 'XDOM-END|Panic on CPU|Kernel panic|Dom0 crashed|halting machine' serial.log 2>/dev/null; then
        sleep 10
        break
    fi
    sleep 5
    t=$((t + 5))
done
kill $pid 2>/dev/null
sleep 1
kill -9 $pid 2>/dev/null
echo "end $(date -u +%FT%TZ) after ${t}s" >>meta.txt
grep -a -E 'Using (FRED|IDT) event delivery|XDOM|DOM0V|returns, [0-9]+ faults|Test result|Fail:|Error|Kernel panic|Panic|crash' serial.log | tr -d '\r' | sed "s|^|xdom $arm fred=$fred: |" | head -40
echo "RUN-END xdom $arm fred=$fred after ${t}s"
