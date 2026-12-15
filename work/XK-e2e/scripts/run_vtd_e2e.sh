set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
P1="$LANE/proof/xen-vtd-fault-regs-rmrr-1"
P2="$LANE/proof/xen-vtd-fault-regs-rmrr-2"
mkdir -p "$P1" "$P2" "$LANE/builds/tiny-dom0"

# Build a minimal 2MB dom0 initramfs using /bin/busybox from host or static C init so PVH dom0 boots in 3 seconds and powers off cleanly!
cat << 'CEOF' > "$LANE/builds/tiny-dom0/init.c"
#include <stdio.h>
#include <unistd.h>
#include <sys/mount.h>
#include <sys/reboot.h>

int main(void)
{
    mount("proc", "/proc", "proc", 0, NULL);
    mount("sysfs", "/sys", "sysfs", 0, NULL);
    printf("\n=== XKE2E_TINY_DOM0_UP ===\n");
    FILE *f = fopen("/proc/cmdline", "r");
    if (f) {
        char buf[512] = {0};
        if (fgets(buf, sizeof(buf), f))
            printf("dom0 cmdline: %s", buf);
        fclose(f);
    }
    fflush(stdout);
    sync();
    reboot(RB_POWER_OFF);
    for (;;) sleep(1);
}
CEOF
gcc -Wall -Wextra -Werror -O2 -static "$LANE/builds/tiny-dom0/init.c" -o "$LANE/builds/tiny-dom0/init"
mkdir -p "$LANE/builds/tiny-dom0/root"/{proc,sys,dev}
cp "$LANE/builds/tiny-dom0/init" "$LANE/builds/tiny-dom0/root/init"
( cd "$LANE/builds/tiny-dom0/root" && find . -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -9 > "$LANE/builds/tiny-dom0/initramfs.cpio.gz" )

QEMU4="$LANE/builds/qemu-4frcd/build/qemu-system-x86_64"
VMLINUZ="/boot/vmlinuz-7.0.0-1021-aws"
if [ ! -r "$VMLINUZ" ]; then
  VMLINUZ="/srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz"
fi
INITRD="$LANE/builds/tiny-dom0/initramfs.cpio.gz"

echo "=== Test 1: xen-vtd-fault-regs-rmrr Patch 1/2 (clear_fault_bits on 4-FRCD VT-d) ==="
for variant in "stock-debugn:stock" "vtd1-debugn:patched" "vtd-debugy:stacked_debugy"; do
  bdir="${variant%%:*}"
  lbl="${variant##*:}"
  XKE2E_SEED_FRCD=1 XKE2E_TRACE_FRCD=1 timeout 75 "$QEMU4" \
    -machine q35,accel=kvm,kernel-irqchip=split -cpu host -smp 2 -m 1536 \
    -device intel-iommu,intremap=on \
    -display none -no-reboot \
    -serial "file:$P1/serial-${lbl}.log" \
    -kernel "$LANE/builds/$bdir/xen" \
    -append "console=com1 com1=115200,8n1 dom0=pvh dom0_mem=512M,max:512M iommu=force,verbose noreboot" \
    -initrd "$VMLINUZ console=hvc0 earlyprintk=xen,$INITRD" \
    > "$P1/qemu-${lbl}.log" 2>&1 || true
  echo "--- [$lbl] QEMU FRCD trace ---"
  cat "$P1/qemu-${lbl}.log"
  echo "--- [$lbl] Xen VT-d & Dom0 boot check ---"
  grep -E "Xen version|VT-D|cap =|Interrupt remapping|XKE2E_TINY_DOM0_UP" "$P1/serial-${lbl}.log" || true
done

echo "=== Test 2: xen-vtd-fault-regs-rmrr Patch 2/2 (for_each_rmrr_device with rmrr=0xf0=00:02.0) ==="
cp "$LANE/logs/rmrr_asan_stock.log" "$P2/asan-stock.log"
cp "$LANE/logs/rmrr_asan_patched.log" "$P2/asan-patched.log"
for variant in "stock-debugy:stock" "vtd2-debugy:patched" "vtd-debugn:stacked_debugn"; do
  bdir="${variant%%:*}"
  lbl="${variant##*:}"
  timeout 75 "$QEMU4" \
    -machine q35,accel=kvm,kernel-irqchip=split -cpu host -smp 2 -m 1536 \
    -device intel-iommu,intremap=on \
    -display none -no-reboot \
    -serial "file:$P2/serial-${lbl}.log" \
    -kernel "$LANE/builds/$bdir/xen" \
    -append "console=com1 com1=115200,8n1 dom0=pvh dom0_mem=512M,max:512M iommu=force,verbose rmrr=0xf0=00:02.0 noreboot" \
    -initrd "$VMLINUZ console=hvc0 earlyprintk=xen,$INITRD" \
    > "$P2/qemu-${lbl}.log" 2>&1 || true
  echo "--- [$lbl] Xen RMRR & Dom0 boot check ---"
  grep -iE "Xen version|VT-D|RMRR|0000:00:02.0|identity mapping|100000|XKE2E_TINY_DOM0_UP" "$P2/serial-${lbl}.log" || true
done
