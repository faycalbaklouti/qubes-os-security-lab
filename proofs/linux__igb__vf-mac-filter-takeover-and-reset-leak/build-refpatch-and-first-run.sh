#!/bin/bash
set -u
R=/srv/work/sriov-verify
cd $R
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) id=$(id -un) groups=$(id -Gn)"
qemu-system-x86_64 -device help 2>/dev/null | grep -w -E 'name "igb"' 
rm -rf initramfs && cp -a rootfs-build/root initramfs
cp scripts/igb_vf_filter_test.py initramfs/igb_vf_filter_test.py
cat > initramfs/init <<'EOF'
#!/bin/sh
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev 2>/dev/null
mount -t tmpfs tmpfs /tmp
mount -t tmpfs tmpfs /run
echo "=== KERNEL: $(uname -a)"
python3 /igb_vf_filter_test.py
echo "=== DMESG (igb/igbvf/macvlan) ==="
dmesg | grep -E 'igb|igbvf|macvlan'
echo "=== END ==="
echo o > /proc/sysrq-trigger
sleep 10
EOF
chmod +x initramfs/init
(cd initramfs && find . -print0 | cpio --null -o -H newc 2>/dev/null | gzip -1) > out/initramfs.cpio.gz
ls -la out/initramfs.cpio.gz
cd src/linux-mainline
if git apply --check $R/scripts/reference-patch-not-for-upstream.patch; then git apply $R/scripts/reference-patch-not-for-upstream.patch; echo PATCH_APPLIED; else echo PATCH_NOT_APPLICABLE; fi
git diff --stat
nice -n 19 make -s O=$R/build/mainline -j24 bzImage > $R/logs/build-refpatch.log 2>&1; echo "refpatch build rc=$?"
cp $R/build/mainline/arch/x86/boot/bzImage $R/out/mainline-refpatch.bzImage
git checkout -- drivers/net/ethernet/intel/igb/igb_main.c
echo "after revert: dirty files=$(git status --porcelain | wc -l) igb_main.c sha256=$(sha256sum drivers/net/ethernet/intel/igb/igb_main.c | cut -c1-16)"
nice -n 19 make -s O=$R/build/mainline -j24 bzImage > $R/logs/build-reverted.log 2>&1; echo "reverted build rc=$?"
cp $R/build/mainline/arch/x86/boot/bzImage $R/out/mainline-reverted.bzImage
cd $R
run_arm() {
  local arm=$1 k=$2 L=$R/logs/run-$1.log
  {
    echo "# arm=$arm kernel=$(basename $k) sha256=$(sha256sum $k | cut -c1-16) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) ksm_run=$(cat /sys/kernel/mm/ksm/run) $(qemu-system-x86_64 --version | head -1)"
    echo "# env: standalone QEMU/KVM VM, emulated Intel 82576 (igb) PF + 2 VFs bound to igbvf in the same guest, external peer = virtio-net on the igb wire (UDP socket netdevs)"
    sudo -n timeout 300 qemu-system-x86_64 -machine q35,accel=kvm -cpu host -m 2048 -smp 2 -nodefaults -display none -serial stdio -no-reboot \
      -kernel $k -initrd $R/out/initramfs.cpio.gz -append "console=ttyS0 panic=-1 loglevel=4" \
      -device pcie-root-port,id=rp1,chassis=1,slot=1 \
      -netdev socket,id=wire,udp=127.0.0.1:47101,localaddr=127.0.0.1:47102 \
      -device igb,netdev=wire,bus=rp1,mac=52:54:00:12:34:56 \
      -netdev socket,id=peer,udp=127.0.0.1:47102,localaddr=127.0.0.1:47101 \
      -device virtio-net-pci,netdev=peer,mac=52:54:00:ee:00:01
    echo "# qemu_rc=$?"
  } > $L 2>&1
  echo "== $arm"; grep -E "^(PROBE|RAR|ENV|\\$ ip link set)|IGB_TEST_COMPLETE|Traceback|Error|qemu_rc" $L | head -60
}
run_arm v6.18.66-stock $R/out/v6.18.66-stock.bzImage
run_arm mainline-stock $R/out/mainline-stock.bzImage
run_arm mainline-refpatch $R/out/mainline-refpatch.bzImage
run_arm mainline-reverted $R/out/mainline-reverted.bzImage
echo TESTS_DONE
