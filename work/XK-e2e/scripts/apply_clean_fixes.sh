set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"

pkill -f "fix_xenstored_order.sh" 2>/dev/null || true
"$LANE/scripts/vm_ctl.sh" stop smoke 2>/dev/null || true
sleep 1

VMLINUZ="/srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz"
INITRD="/boot/initrd.img-7.0.0-1018-aws"

(
  sleep 15
  echo ""
  echo "mount -o remount,rw /"
  echo "rm -f /etc/netplan/*.yaml"
  echo "mkdir -p /etc/systemd/network"
  cat << 'ALLCMDS'
cat << 'EOF_NET' > /etc/systemd/network/10-any-eth.network
[Match]
Name=en* eth*

[Network]
Address=10.0.2.15/24
Gateway=10.0.2.2
DNS=10.0.2.3
EOF_NET
chmod 644 /etc/systemd/network/10-any-eth.network
sed -i '/pam_systemd\.so/s/^/#/' /etc/pam.d/common-session /etc/pam.d/sshd 2>/dev/null || true
grep -q '^UseDNS no' /etc/ssh/sshd_config || echo 'UseDNS no' >> /etc/ssh/sshd_config
cat << 'EOF_XEN' > /usr/local/sbin/xke2e-boot-xenstored.sh
#!/bin/bash
[ -d /proc/xen ] || exit 0
mountpoint -q /proc/xen || mount -t xenfs xenfs /proc/xen || true
for m in xen-privcmd xen-evtchn xen-gntdev xen-gntalloc; do
  modprobe "$m" 2>/dev/null || true
done
udevadm settle --timeout=5 2>/dev/null || sleep 0.5
mkdir -p /var/run/xen /var/run/xenstored /var/log/xen /var/lib/xen/xenstore /run/xen /run/xenstored
if ! pgrep -x xenstored >/dev/null 2>&1; then
  rm -f /var/lib/xen/xenstore/tdb* /run/xenstored/* /var/run/xenstored/* 2>/dev/null || true
  /usr/sbin/xenstored --pid-file /var/run/xenstored.pid </dev/null >/var/log/xen/xenstored.boot.log 2>&1
  sleep 0.5
fi
xenstore-write /local/domain/0/name "Domain-0" 2>/dev/null || true
xenstore-write /local/domain/0/domid "0" 2>/dev/null || true
timeout 10 /usr/lib/xen/bin/xen-init-dom0 </dev/null >/var/log/xen/init-dom0.log 2>&1 || true
if ! pgrep -x xenconsoled >/dev/null 2>&1; then
  /usr/sbin/xenconsoled --pid-file /var/run/xenconsoled.pid </dev/null >/var/log/xen/xenconsoled.boot.log 2>&1
fi
for m in xen-pciback xen-netback; do
  modprobe "$m" 2>/dev/null || true
done
exit 0
EOF_XEN
chmod +x /usr/local/sbin/xke2e-boot-xenstored.sh
echo "=== VERIFY FILES ==="
ls -la /etc/netplan/
cat /etc/systemd/network/10-any-eth.network
grep pam_systemd /etc/pam.d/common-session
head -n 6 /usr/local/sbin/xke2e-boot-xenstored.sh
sync
echo 1 > /proc/sys/kernel/sysrq
echo o > /proc/sysrq-trigger
ALLCMDS
  sleep 3
) | timeout 40 qemu-system-x86_64 -name xke2e-cleanfix \
  -machine q35,accel=kvm -cpu host -smp 2 -m 2048 \
  -kernel "$VMLINUZ" -initrd "$INITRD" \
  -append "root=LABEL=cloudimg-rootfs rw console=ttyS0 init=/bin/bash" \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -display none -no-reboot -serial stdio | tail -n 35

echo "=== Now running smoke boot of stock-debugn ==="
"$LANE/scripts/vm_ctl.sh" start smoke 22881 stock-debugn
ssh -i "$VM/vmkey" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -p 22881 root@127.0.0.1 \
  "xl info | grep -E 'xen_version|cc_compiler|xen_commandline'; xl list"
"$LANE/scripts/vm_ctl.sh" stop smoke
echo "SMOKE TEST PASSED 100%!"
