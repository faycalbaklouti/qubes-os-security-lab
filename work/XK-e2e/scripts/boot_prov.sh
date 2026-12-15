set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
mkdir -p "$VM/seed"

if [ ! -f "$VM/noble-base.img" ]; then
  cp /srv/qubes-lab/runs/completion-20261212/H1-e2e/vm/noble.img "$VM/noble-base.img"
fi
if [ ! -f "$VM/vmkey" ]; then
  ssh-keygen -t ed25519 -N "" -f "$VM/vmkey" -q
fi
PUB=$(cat "$VM/vmkey.pub")
cat << EOF > "$VM/seed/user-data"
#cloud-config
users:
  - name: root
    ssh_authorized_keys: ["$PUB"]
disable_root: false
ssh_pwauth: false
chpasswd: {expire: false, list: ["root:xen"]}
package_update: false
EOF
cat << EOF > "$VM/seed/meta-data"
instance-id: xke2e
local-hostname: xke2e
EOF

# Build NoCloud seed disk using mke2fs -L cidata -d (built into e2fsprogs!)
rm -f "$VM/seed.iso"
truncate -s 4M "$VM/seed.iso"
/sbin/mke2fs -q -t ext4 -L cidata -d "$VM/seed" "$VM/seed.iso"

if [ ! -f "$VM/base-dom0.qcow2" ]; then
  qemu-img create -f qcow2 -b "$VM/noble-base.img" -F qcow2 "$VM/base-dom0.qcow2" 16G
fi

if [ -f "$VM/qemu-prov.pid" ] && kill -0 $(cat "$VM/qemu-prov.pid") 2>/dev/null; then
  echo "Provision VM already running"
else
  qemu-system-x86_64 -name xke2e-prov -machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 8192 \
    -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
    -drive file="$VM/seed.iso",if=virtio,format=raw,readonly=on \
    -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22881-:22 -device virtio-net-pci,netdev=n0 \
    -display none -serial file:"$VM/serial-prov.log" \
    -monitor unix:"$VM/mon-prov.sock",server,nowait \
    -pidfile "$VM/qemu-prov.pid" -daemonize
fi

for i in $(seq 1 45); do
  if ssh -i "$VM/vmkey" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 -p 22881 root@127.0.0.1 "uname -a && ls -la /boot/ && grep -E 'CONFIG_XEN_DOM0|CONFIG_XEN_PCIDEV_BACKEND|CONFIG_XEN_GNTALLOC|CONFIG_XEN_GNTDEV|CONFIG_XEN_EVTCHN' /boot/config-\$(uname -r)" 2>/dev/null; then
    exit 0
  fi
  sleep 2
done
echo "SSH timeout; tailing serial-prov.log:"
tail -n 40 "$VM/serial-prov.log"
exit 1
