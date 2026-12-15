#!/bin/bash
set -ex
D=/srv/qubes-lab/runs/completion-20261212/EXP-U3-ver/vm
cd $D
B=https://yum.qubes-os.org/r4.3/current/dom0/fc41/rpm
curl -sSfLO $B/xen-hypervisor-4.19.6-5.fc41.x86_64.rpm
curl -sSfLO $B/qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm
[ -f id ] || ssh-keygen -t ed25519 -N '' -f id -q
qemu-img create -f qcow2 -F qcow2 -b Fedora-Cloud-Base-Generic-41-1.4.x86_64.qcow2 root.qcow2 20G
qemu-img create -f qcow2 esp.qcow2 1G
cp /usr/share/OVMF/OVMF_VARS_4M.fd vars.fd
mkdir -p seed
cat > seed/meta-data <<M
instance-id: expu3ver
local-hostname: xefi-test
M
cat > seed/user-data <<U
#cloud-config
users:
  - name: root
    ssh_authorized_keys:
      - $(cat id.pub)
disable_root: false
ssh_pwauth: false
U
xorriso -as mkisofs -o seed.iso -V cidata -J -r seed/ 2>/dev/null
ls -la
