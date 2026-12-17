#!/bin/bash
set -euo pipefail
B=/srv/e2e/xcsver
VM=$B/vm
M=$B/mnt
NBD=/dev/nbd7
echo "offline-fix2 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then echo "VM still running" >&2; exit 1; fi
[ "$(cat /sys/block/nbd7/size)" = 0 ] || { echo "nbd7 busy" >&2; exit 1; }
qemu-nbd --connect=$NBD "$VM/xcsver.qcow2"
sleep 2
partprobe $NBD || true
printf qubeslab | cryptsetup open --key-file=- ${NBD}p3 xcsver-luks
vgchange -ay --devices /dev/mapper/xcsver-luks qubes_dom0
mount /dev/qubes_dom0/root "$M"
lab() { python3 -c 'import os,sys; v=os.getxattr(sys.argv[1],"security.selinux") if "security.selinux" in os.listxattr(sys.argv[1]) else b"<none>"; print(sys.argv[1], v.decode().rstrip("\x00"))' "$1"; }
grep -n -E 'systemctl enable|Created symlink|Failed|error' "$M/root/ks-post-xcsver.log" | tail -8 || true
tail -5 "$M/root/ks-post-xcsver.log"
for f in /usr/local/sbin/lab-virtio-sshd /etc/systemd/system/lab-virtio-sshd.service /etc/ssh/sshd_config.d/10-lab.conf /root/.ssh/authorized_keys /etc/ssh/sshd_config /usr/sbin/sshd; do lab "$M$f"; done
mkdir -p "$M/etc/systemd/system/multi-user.target.wants"
ln -sf /etc/systemd/system/lab-virtio-sshd.service "$M/etc/systemd/system/multi-user.target.wants/lab-virtio-sshd.service"
python3 - "$M" <<'PY'
import os, sys, glob
m = sys.argv[1]
for f in glob.glob(m + "/etc/ssh/ssh_host_*_key*"):
    os.setxattr(f, "security.selinux", b"system_u:object_r:sshd_key_t:s0\x00")
for f in [m + "/root/xcs"] + glob.glob(m + "/root/xcs/**", recursive=True):
    os.setxattr(f, "security.selinux", b"system_u:object_r:admin_home_t:s0\x00")
PY
for f in "$M"/etc/ssh/ssh_host_ed25519_key "$M"/root/xcs/xcs-test.sh; do lab "$f"; done
lab "$M/etc/systemd/system/multi-user.target.wants"
ls -la "$M/etc/systemd/system/multi-user.target.wants/" | grep lab
systemctl --root="$M" is-enabled lab-virtio-sshd.service || true
sync
umount "$M"
vgchange -an --devices /dev/mapper/xcsver-luks qubes_dom0
cryptsetup close xcsver-luks
qemu-nbd --disconnect $NBD
echo OFFLINE_FIX2_DONE
