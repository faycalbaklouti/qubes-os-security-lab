#!/bin/bash
set -euo pipefail

BASE=/tmp/xl021b-vms
K=/srv/qubes-lab/xenlab
KEY=$K/keys/xenlab_ed25519
SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null
  -o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5
  -o ServerAliveInterval=15 -o ServerAliveCountMax=4)

cmd=${1:-}
name=${2:-}

vm_pid() {
  local d="$BASE/$1" pid
  [ -f "$d/qemu.pid" ] || return 1
  pid=$(cat "$d/qemu.pid" 2>/dev/null) || return 1
  [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null || return 1
  tr '\0' '\n' < "/proc/$pid/cmdline" 2>/dev/null | grep -q "xl021b-$1" || return 1
  echo "$pid"
}

case "$cmd" in
  start)
    image=${3:-xen44}
    build=${4:-release}
    port=${5:-22531}
    xen_args=${XEN_ARGS:-"iommu=force,intremap,verbose"}
    mem_mb=${MEM_MB:-6144}
    vcpus=${VCPUS:-4}

    sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8

    d="$BASE/$name"
    if vm_pid "$name" >/dev/null; then
      echo "xl021b_vm: $name already running" >&2
      exit 1
    fi
    mkdir -p "$d"
    rm -f "$d/disk.qcow2" "$d/cfg.img" "$d/serial.sock" "$d/qmp.sock" "$d/qemu.pid"
    [ -f "$d/serial.log" ] && mv "$d/serial.log" "$d/serial-$(date -u +%Y%m%dT%H%M%SZ).log"

    qemu-img create -q -f qcow2 -F qcow2 -b "$K/images/$image.qcow2" "$d/disk.qcow2"
    printf "set xenlab_default=xen-%s\nset xenlab_xen_args='%s'\n" "$build" "$xen_args" > "$d/xenlab.cfg"
    mkfs.vfat -n XENLABCFG -C "$d/cfg.img" 1024 >/dev/null
    mcopy -i "$d/cfg.img" "$d/xenlab.cfg" ::xenlab.cfg
    echo "$port" > "$d/port"

    qemu-system-x86_64 -name "xl021b-$name,process=xl021b-$name" \
      -machine q35,accel=kvm,mem-merge=off,kernel-irqchip=split \
      -global ICH9-LPC.noreboot=true \
      -device intel-iommu,intremap=on,caching-mode=on \
      -cpu host,+invtsc -smp "$vcpus" -m "$mem_mb" -mem-prealloc \
      -drive file="$d/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
      -drive file="$d/cfg.img",format=raw,if=virtio,readonly=on \
      -netdev user,id=n0,hostfwd=tcp:127.0.0.1:${port}-:22 \
      -device virtio-net-pci,netdev=n0 \
      -device edu,addr=05.0 \
      -device edu,addr=06.0 \
      -device nec-usb-xhci,addr=07.0,msi=on,msix=off,intrs=4 \
      -chardev "socket,id=ser0,path=$d/serial.sock,server=on,wait=off,logfile=$d/serial.log" \
      -serial chardev:ser0 \
      -qmp "unix:$d/qmp.sock,server=on,wait=off" \
      -display none -pidfile "$d/qemu.pid" -daemonize

    t0=$SECONDS
    until ssh "${SSH_OPTS[@]}" -p "$port" <email> "cat /proc/sys/kernel/random/boot_id" </dev/null >/dev/null 2>&1; do
      if ! vm_pid "$name" >/dev/null; then
        echo "xl021b_vm: QEMU exited during boot!" >&2
        tail -n 40 "$d/serial.log" | tr -d '\r' >&2
        exit 1
      fi
      if [ $((SECONDS - t0)) -ge 180 ]; then
        echo "xl021b_vm: timeout waiting for ssh!" >&2
        tail -n 40 "$d/serial.log" | tr -d '\r' >&2
        exit 1
      fi
      sleep 1
    done
    echo "xl021b_vm: $name ($image $build) booted on port $port in $((SECONDS - t0))s"
    ;;

  ssh)
    port=$(cat "$BASE/$name/port")
    shift 2
    ssh "${SSH_OPTS[@]}" -p "$port" <email> "$@"
    ;;

  copy)
    port=$(cat "$BASE/$name/port")
    scp -r "${SSH_OPTS[@]}" -P "$port" "$3" "<email>:$4"
    ;;

  qmp)
    hmp_cmd="$3"
    python3 - "$BASE/$name/qmp.sock" "$hmp_cmd" <<'PY'
import json, socket, sys
sock_path, hmp = sys.argv[1], sys.argv[2]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(5)
s.connect(sock_path)
f = s.makefile("rw")
f.readline()
f.write(json.dumps({"execute": "qmp_capabilities"}) + "\n"); f.flush()
f.readline()
f.write(json.dumps({"execute": "human-monitor-command", "arguments": {"command-line": hmp}}) + "\n"); f.flush()
resp = json.loads(f.readline())
print(resp.get("return", resp), end="")
PY
    ;;

  serial-tail)
    nlines=${3:-120}
    tr -d '\r' < "$BASE/$name/serial.log" | tail -n "$nlines"
    ;;

  stop)
    d="$BASE/$name"
    if pid=$(vm_pid "$name"); then
      kill "$pid" 2>/dev/null || true
      for _ in $(seq 1 20); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.5
      done
      kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null || true
    fi
    rm -f "$d/disk.qcow2" "$d/cfg.img" "$d/serial.sock" "$d/qmp.sock" "$d/qemu.pid" "$d/port"
    echo "xl021b_vm: $name stopped and overlay removed"
    ;;

  *)
    echo "usage: xl021b_vm.sh start|ssh|copy|qmp|serial-tail|stop NAME ..." >&2
    exit 2
    ;;
esac
