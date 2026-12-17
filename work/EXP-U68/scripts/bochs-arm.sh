#!/bin/sh
# usage: bochs-arm.sh <arm> <xen image path> <initramfs path> <time limit in seconds> [cpu model]
set -u
L=/srv/lanes/EXP-U68/live; D=$L/bochs
arm=$1 xen=$2 irfs=$3 limit=$4 model=${5:-ryzen}
R=$L/bochs-runs/$arm
rm -rf "$R"; mkdir -p "$R/iso/boot/grub"
cp "$xen" "$R/iso/boot/xen"; cp "$L/boot/vmlinuz-dom0" "$R/iso/boot/vmlinuz"; cp "$irfs" "$R/iso/boot/initrd.gz"
xcmd="loglvl=all guest_loglvl=all console=com1 com1=115200,8n1 console_timestamps=boot dom0_mem=384M,max:384M dom0_max_vcpus=1 iommu=0 watchdog=0 bootscrub=0 noreboot smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096"
kcmd="console=hvc0 earlyprintk=xen rdinit=/init loglevel=5 mitigations=off"
cat >"$R/iso/boot/grub/grub.cfg" <<EOF
set timeout=0
set default=0
serial --unit=0 --speed=115200
terminal_input serial
terminal_output serial
menuentry "xen $arm" {
    insmod gzio
    insmod multiboot2
    multiboot2 /boot/xen $xcmd
    module2 /boot/vmlinuz $kcmd
    module2 /boot/initrd.gz
}
EOF
grub-mkrescue -o "$R/boot.iso" "$R/iso" >"$R/mkrescue.log" 2>&1 || { tail -3 "$R/mkrescue.log"; echo "RUN-FAILED mkrescue"; exit 1; }
B=$D/inst/share/bochs
cat >"$R/bochsrc" <<EOF
megs: 1024
cpu: model=$model, count=1, ips=100000000, reset_on_triple_fault=0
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
  echo "U68-BOCHS arm=$arm host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null) start=$(date -u +%FT%TZ)"
  echo "U68-BOCHS bochs=$(git -C $D/Bochs log -1 --format=%H) model=$model count=1"
  for f in xen vmlinuz initrd.gz; do echo "U68-BOCHS $f sha256=$(sha256sum "$R/iso/boot/$f" | cut -d' ' -f1)"; done
  echo "U68-BOCHS xen_cmdline=$xcmd"
  echo "U68-BOCHS dom0_cmdline=$kcmd"
} >"$R/meta.txt"
cd "$R"
nice -n 19 "$D/inst/bin/bochs" -q -f bochsrc >bochs.out 2>&1 &
pid=$!
t=0
while kill -0 $pid 2>/dev/null && [ $t -lt "$limit" ]; do
  if grep -q -E 'U68-XDOM-END|Panic on CPU|Kernel panic|Dom0 crashed|Hardware Dom0 crashed' serial.log 2>/dev/null; then sleep 10; break; fi
  sleep 5; t=$((t + 5))
done
kill $pid 2>/dev/null; sleep 1; kill -9 $pid 2>/dev/null
echo "U68-BOCHS end=$(date -u +%FT%TZ) after=${t}s" >>meta.txt
echo "ARM-DONE $arm after ${t}s"
