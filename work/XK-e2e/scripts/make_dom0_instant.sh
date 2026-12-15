set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"

"$LANE/scripts/vm_ctl.sh" stop w1rel 2>/dev/null || true
"$LANE/scripts/vm_ctl.sh" stop w1dbg1 2>/dev/null || true
"$LANE/scripts/vm_ctl.sh" stop w1dbg2 2>/dev/null || true

VMLINUZ="/srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz"
INITRD="/boot/initrd.img-7.0.0-1018-aws"

(
  sleep 6
  echo "mount -o remount,rw /"
  echo "rm -f /etc/systemd/system/multi-user.target.wants/xke2e-dom0.service"
  echo "ln -sf /dev/null /etc/systemd/system/ldconfig.service"
  echo "ln -sf /dev/null /etc/systemd/system/systemd-journal-catalog-update.service"
  echo "ln -sf /dev/null /etc/systemd/system/systemd-update-done.service"
  echo "ldconfig"
  cat << 'UPD'
cat << 'S2' > /usr/local/sbin/xke2e-dom0-init.sh
#!/bin/bash
set -e
mountpoint -q /proc/xen || mount -t xenfs xenfs /proc/xen || true
for m in xen-privcmd xen-evtchn xen-gntdev xen-gntalloc xen-pciback xen-netback; do
  modprobe "$m" 2>/dev/null || true
done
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
S2
chmod +x /usr/local/sbin/xke2e-dom0-init.sh
UPD
  echo "sync"
  echo "echo 1 > /proc/sys/kernel/sysrq; echo o > /proc/sysrq-trigger"
  sleep 2
) | timeout 25 qemu-system-x86_64 -name xke2e-instant \
  -machine q35,accel=kvm -cpu host -smp 2 -m 2048 \
  -kernel "$VMLINUZ" -initrd "$INITRD" \
  -append "root=LABEL=cloudimg-rootfs rw console=ttyS0 init=/bin/bash" \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -display none -no-reboot -serial stdio | tail -n 20

# Update vm_ctl.sh to run /usr/local/sbin/xke2e-dom0-init.sh && xl list once SSH is reachable
sed -i 's|if $SSH "xl list >/dev/null" 2>/dev/null;|if $SSH "/usr/local/sbin/xke2e-dom0-init.sh \&\& xl list >/dev/null" 2>/dev/null;|' "$LANE/scripts/vm_ctl.sh"
echo "INSTANT DOM0 SEALED AND vm_ctl.sh UPDATED!"
