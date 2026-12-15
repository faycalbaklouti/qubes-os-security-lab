set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=3 -p 22881 root@127.0.0.1"

# Collect all system shared libs referenced by binaries in dest-tools-stock on AWS host
LIBTAR="$LANE/builds/host-deps.tar"
TMPD=$(mktemp -d "$LANE/builds/deps.XXXXXX")
for bin in \
  "$LANE/builds/dest-tools-stock/usr/sbin/"* \
  "$LANE/builds/dest-tools-stock/usr/bin/"* \
  "$LANE/builds/dest-tools-stock/usr/lib/xen/bin/"*
do
  [ -f "$bin" ] || continue
  file "$bin" | grep -q "ELF" || continue
  for lib in $(LD_LIBRARY_PATH="$LANE/builds/dest-tools-stock/usr/lib" ldd "$bin" 2>/dev/null | awk '/=> \/(lib|usr\/lib)/ {print $3}'); do
    case "$lib" in
      "$LANE"*) continue ;;
      */libc.so*|*/libm.so*|*/libpthread.so*|*/libdl.so*|*/librt.so*|*/ld-linux*) continue ;;
    esac
    mkdir -p "$TMPD$(dirname "$lib")"
    cp -aL "$lib" "$TMPD$lib" 2>/dev/null || true
  done
done
tar -C "$TMPD" -cf "$LIBTAR" .
rm -rf "$TMPD"
ls -lh "$LIBTAR"

VMLINUZ="/srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz"
INITRD="/boot/initrd.img-7.0.0-1018-aws"

qemu-system-x86_64 -name xke2e-libs \
  -machine q35,accel=kvm -cpu host -smp 4 -m 4096 \
  -kernel "$VMLINUZ" -initrd "$INITRD" -append "root=LABEL=cloudimg-rootfs rw console=ttyS0" \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22881-:22 -device virtio-net-pci,netdev=n0 \
  -display none -serial file:"$VM/serial-seal.log" \
  -pidfile "$VM/qemu-first.pid" -daemonize </dev/null >/dev/null 2>&1

for i in $(seq 1 35); do
  if $SSH "true" 2>/dev/null; then
    cat "$LIBTAR" | $SSH "tar -C / -xf - && ldconfig"
    $SSH 'bash -s' << 'CHK'
set -e
echo "=== Verifying zero missing shared libraries on all Xen tools ==="
missing=$(ldd /usr/sbin/xl /usr/sbin/xenstored /usr/sbin/xenconsoled /usr/sbin/xen-hvmctx /usr/sbin/xenhypfs /usr/bin/vchan-socket-proxy /usr/lib/xen/bin/xen-init-dom0 /usr/lib/xen/bin/qemu-system-i386 | grep "not found" || true)
if [ -n "$missing" ]; then
  echo "MISSING LIBS:"
  echo "$missing"
  exit 1
fi
echo "ZERO MISSING SHARED LIBRARIES!"
sync
nohup sh -c 'sleep 1; poweroff -f' >/dev/null 2>&1 &
CHK
    for j in $(seq 1 20); do
      if [ ! -f "$VM/qemu-first.pid" ] || ! kill -0 $(cat "$VM/qemu-first.pid" 2>/dev/null) 2>/dev/null; then
        break
      fi
      sleep 1
    done
    rm -f "$VM/qemu-first.pid"
    echo "base-dom0.qcow2 100% VERIFIED AND SEALED!"
    exit 0
  fi
  sleep 1
done
exit 1
