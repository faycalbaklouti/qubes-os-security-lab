#!/bin/bash
# Lane B2F: fetch + verify + boot FreeBSD 14.5 BASIC-CLOUDINIT-zfs under KVM
set -euo pipefail
D=/srv/qubes-lab/runs/B2F
cd "$D"
B=https://download.freebsd.org/releases/VM-IMAGES/14.5-RELEASE/amd64/Latest
F=FreeBSD-14.5-RELEASE-amd64-BASIC-CLOUDINIT-zfs.qcow2.xz
curl -sSf -o CHECKSUM.SHA256 $B/CHECKSUM.SHA256
[ -f "$F" ] || curl -sSf -o "$F" "$B/$F"
want=$(grep "($F)" CHECKSUM.SHA256 | awk '{print $NF}')
got=$(sha256sum "$F" | awk '{print $1}')
echo "want=$want got=$got" | tee sha256-check.txt
[ "$want" = "$got" ] || { echo SHA MISMATCH; exit 1; }
[ -f base.qcow2 ] || xz -dkc "$F" > base.qcow2
qemu-img create -f qcow2 -F qcow2 -b base.qcow2 vm.qcow2 40G
[ -f id_b2f ] || ssh-keygen -q -t ed25519 -N '' -f id_b2f
mkdir -p seed
cat > seed/meta-data <<EOF
instance-id: b2f-fbsd
local-hostname: b2f-fbsd
EOF
cat > seed/user-data <<EOF
#cloud-config
ssh_authorized_keys:
  - $(cat id_b2f.pub)
EOF
genisoimage -quiet -output seed.iso -volid cidata -joliet -rock seed/user-data seed/meta-data 2>/dev/null || \
  xorriso -as mkisofs -quiet -o seed.iso -V cidata -J -r seed/user-data seed/meta-data
qemu-system-x86_64 -enable-kvm -cpu host -smp 8 -m 8192 -name b2f-fbsd \
  -drive file=vm.qcow2,if=virtio,format=qcow2 \
  -drive file=seed.iso,if=virtio,media=cdrom,format=raw \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:2245-:22 -device virtio-net-pci,netdev=n0 \
  -display none -serial file:$D/serial.log -pidfile $D/qemu.pid -daemonize
echo booted pid $(cat qemu.pid)
