#!/bin/bash
set -euo pipefail
B=/srv/e2e/xcsver
VM=$B/vm
M=$B/mnt
NBD=/dev/nbd7
echo "offline-fix3 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then echo "VM still running" >&2; exit 1; fi
if ! mountpoint -q "$M"; then
  [ "$(cat /sys/block/nbd7/size)" = 0 ] || { echo "nbd7 busy but not mounted" >&2; exit 1; }
  qemu-nbd --connect=$NBD "$VM/xcsver.qcow2"; sleep 2; partprobe $NBD || true
  printf qubeslab | cryptsetup open --key-file=- ${NBD}p3 xcsver-luks
  vgchange -ay --devices /dev/mapper/xcsver-luks qubes_dom0
  mount /dev/qubes_dom0/root "$M"
fi
ls -la "$M/usr/sbin/sshd" 2>&1 || true
grep -i -E 'openssh|missing' "$M/root/ks-post-xcsver.log" | head -3 || true
ls "$M/var/log/anaconda/" 2>/dev/null | head; grep -h -i -E "openssh-server" "$M"/var/log/anaconda/packaging.log 2>/dev/null | head -3 || true
install -m 755 "$B/lab-agent.py" "$M/usr/local/sbin/lab-agent.py"
install -m 644 "$B/lab-agent.service" "$M/etc/systemd/system/lab-agent.service"
rm -f "$M/etc/systemd/system/multi-user.target.wants/lab-virtio-sshd.service"
ln -sf /etc/systemd/system/lab-agent.service "$M/etc/systemd/system/multi-user.target.wants/lab-agent.service"
python3 - "$M" <<'PY'
import os, sys, glob
m = sys.argv[1]
def label(path, ctx, follow=True):
    os.setxattr(path, "security.selinux", ctx.encode() + b"\x00", follow_symlinks=follow)
label(m + "/usr/local/sbin/lab-agent.py", "system_u:object_r:bin_t:s0")
label(m + "/etc/systemd/system/lab-agent.service", "system_u:object_r:systemd_unit_file_t:s0")
label(m + "/etc/systemd/system/multi-user.target.wants/lab-agent.service", "system_u:object_r:systemd_unit_file_t:s0", False)
for f in glob.glob(m + "/etc/ssh/ssh_host_*_key*"):
    os.remove(f)
for f in [m + "/root/xcs"] + glob.glob(m + "/root/xcs/**", recursive=True):
    label(f, "system_u:object_r:admin_home_t:s0")
for f in ["/usr/local/sbin/lab-agent.py", "/etc/systemd/system/lab-agent.service", "/root/xcs/xcs-test.sh", "/usr/bin/python3"]:
    p = m + f
    print(f, os.getxattr(p, "security.selinux").decode().rstrip("\x00"))
PY
ls -la "$M/etc/systemd/system/multi-user.target.wants/" | grep -E 'lab-' || true
ls -la "$M/etc/systemd/system/initial-setup.service"
sync
umount "$M"
vgchange -an --devices /dev/mapper/xcsver-luks qubes_dom0
cryptsetup close xcsver-luks
qemu-nbd --disconnect $NBD
echo OFFLINE_FIX3_DONE
