#!/bin/bash
# usage: run-arm.sh <arm> <kvm|tcg> <cpu-model> <xen-image> <initramfs> <timeout-seconds>
set -u
D=/srv/e2e/EXP-U68; arm=$1; accel=$2; cpu=$3; xen=$4; irfs=$5; tmo=$6
mkdir -p $D/logs; log=$D/logs/$arm.serial.log
{
  echo "U68-RUN arm=$arm host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) start=$(date -u +%FT%TZ)"
  echo "U68-RUN qemu=$(qemu-system-x86_64 --version | head -1) accel=$accel cpu=$cpu"
  echo "U68-RUN xen_extra_options='${XEN_EXTRA:-}'"
  echo "U68-RUN xen=$xen sha256=$(sha256sum $D/boot/$xen | cut -c1-64) initramfs=$irfs sha256=$(sha256sum $D/boot/$irfs | cut -c1-64) dom0=vmlinuz-dom0 sha256=$(sha256sum $D/boot/vmlinuz-dom0 | cut -c1-64)"
} > $log
timeout $tmo qemu-system-x86_64 -name e2e-exp-u68-$arm -machine q35 -accel $accel -cpu $cpu -smp 2 -m 3072 \
  -display none -no-reboot -monitor none -serial file:$log.qemu \
  -kernel $D/boot/$xen \
  -append "console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all dom0_mem=768M,max:768M dom0_max_vcpus=1 smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 ${XEN_EXTRA:-}" \
  -initrd "$D/boot/vmlinuz-dom0 console=hvc0 earlyprintk=xen loglevel=6,$D/boot/$irfs"
rc=$?
cat $log.qemu >> $log; rm -f $log.qemu
echo "U68-RUN end=$(date -u +%FT%TZ) qemu_rc=$rc" >> $log
echo "ARM-DONE $arm rc=$rc"
