set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"

rm -f "$VM/seed.iso" "$VM/base-dom0.qcow2" "$VM/serial-prov.log"
xorriso -as mkisofs -output "$VM/seed.iso" -volid cidata -joliet -rock "$VM/seed/user-data" "$VM/seed/meta-data" >/dev/null 2>&1
qemu-img create -f qcow2 -b "$VM/noble-base.img" -F qcow2 "$VM/base-dom0.qcow2" 16G >/dev/null

qemu-system-x86_64 -name xke2e-prov -machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 8192 \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -drive file="$VM/seed.iso",if=virtio,format=raw,readonly=on \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22881-:22 -device virtio-net-pci,netdev=n0 \
  -display none -serial file:"$VM/serial-prov.log" \
  -monitor unix:"$VM/mon-prov.sock",server,nowait \
  -pidfile "$VM/qemu-prov.pid" -daemonize </dev/null >/dev/null 2>&1

for i in $(seq 1 40); do
  if ssh -i "$VM/vmkey" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 -p 22881 root@127.0.0.1 \
    "uname -a && ls -la /boot/ && grep -E 'CONFIG_XEN_DOM0|CONFIG_XEN_PCIDEV_BACKEND|CONFIG_XEN_GNTALLOC|CONFIG_XEN_GNTDEV|CONFIG_XEN_EVTCHN|CONFIG_XEN_PRIVCMD' /boot/config-\$(uname -r)" 2>/dev/null; then
    exit 0
  fi
  sleep 2
done
tail -n 30 "$VM/serial-prov.log"
exit 1
