#!/bin/sh
set -u
D=/srv/qubes-lab/runs/EXP-U56-ver/bochs
arm=$1 test=$2 fred=$3 limit=$4 vcpus=${5:-1} modcmd=${6:-}
tag="$arm-$test-fred$fred"
[ -n "$modcmd" ] && tag="$tag-$modcmd"
R=$D/runs/$tag
rm -rf "$R"
mkdir -p "$R/iso/boot/grub"
cp "$D/arms/xen-$arm.gz" "$R/iso/boot/xen.gz"
cp "$D/xtf/$test" "$R/iso/boot/test"
cmdline="loglvl=all guest_loglvl=all noreboot console_timestamps=boot console=com1 com1=115200,8n1 fred=$fred bootscrub=0 dom0_mem=64M dom0_max_vcpus=$vcpus sync_console iommu=0 watchdog=0"
cat >"$R/iso/boot/grub/grub.cfg" <<EOF
set timeout=0
set default=0
serial --unit=0 --speed=115200
terminal_input serial
terminal_output serial
menuentry "xen $arm $test fred=$fred" {
    insmod gzio
    insmod multiboot2
    multiboot2 /boot/xen.gz $cmdline
    module2 /boot/test $modcmd
}
EOF
grub-mkrescue -o "$R/boot.iso" "$R/iso" >"$R/mkrescue.log" 2>&1 || { tail -5 "$R/mkrescue.log"; echo "RUN-FAILED mkrescue $tag"; exit 1; }
B=$D/inst/share/bochs
cat >"$R/bochsrc" <<EOF
megs: 512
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
    echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run)"
    echo "bochs $(git -C "$D/Bochs" log -1 --format=%H) model wildcat_lake"
    echo "xen $arm sha256 $(sha256sum "$R/iso/boot/xen.gz" | cut -d' ' -f1)"
    echo "xtf $test sha256 $(sha256sum "$R/iso/boot/test" | cut -d' ' -f1)"
    echo "cmdline $cmdline"
    echo "modcmd $modcmd"
    echo "start $(date -u +%FT%TZ)"
} >"$R/meta.txt"
cd "$R"
nice -n 10 "$D/inst/bin/bochs" -q -f bochsrc >bochs.out 2>&1 &
pid=$!
t=0
while kill -0 $pid 2>/dev/null && [ $t -lt "$limit" ]; do
    if grep -q -E 'Test result:|Panic on CPU|halting machine|Reboot in' serial.log 2>/dev/null; then
        sleep 8
        break
    fi
    sleep 4
    t=$((t + 4))
done
kill $pid 2>/dev/null
sleep 1
kill -9 $pid 2>/dev/null
echo "end $(date -u +%FT%TZ) after ${t}s" >>meta.txt
rm -f "$R/boot.iso"
rm -rf "$R/iso"
grep -a -E 'Using (FRED|IDT) event delivery|Test result:|Panic on CPU|Fail:|Error:|vec [0-9]+, ec|Phase [12]|returns, [0-9]+ faults|leaked\[|vCPU1 page faults|domain_crash|crashed' serial.log | tr -d '\r' | sed "s|^|$tag: |"
echo "RUN-END $tag after ${t}s"
