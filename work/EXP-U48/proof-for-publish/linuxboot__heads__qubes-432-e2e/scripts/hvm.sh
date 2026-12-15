#!/bin/bash
set -euo pipefail
W=/srv/qubes-lab/runs/completion-20261212/EXP-U48
VMD="${VMD:-$W/vm}"
IMG="docker.io/tlaurion/heads-dev-env@sha256:96f8f91c6464305c4a990d59f9ef93910c16c7fd0501a46b43b34a4600a368de"
NAME="${NAME:-exp-u48-heads}"
case "${1:-}" in
  init)
    mkdir -p "$VMD/shots"
    [ -f "$VMD/u48h.qcow2" ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 "$VMD/u48h.qcow2"
    if [ ! -f "$VMD/usb_fd.raw" ]; then
      podman run --rm -v "$W:$W" "$IMG" bash -c "source /devenv.sh >/dev/null 2>&1; qemu-img create -q -f raw $VMD/usb_fd.raw 2G && parted -s $VMD/usb_fd.raw mklabel msdos mkpart primary ext4 2048s 100% && mkfs.ext4 -q -F -E offset=1048576 $VMD/usb_fd.raw && echo USB_OK"
    fi
    qemu-img info "$VMD/u48h.qcow2" | head -6
    ;;
  start)
    ROM="${2:?rom path}"
    podman rm -f "$NAME" >/dev/null 2>&1 || true
    podman run -d --name "$NAME" --group-add keep-groups --device /dev/kvm -e VMNAME="${VMNAME:-u48h}" \
      -v "$W:$W" -v /srv/e2e/base:/srv/e2e/base:ro \
      "$IMG" bash "$W/run_in_ctr.sh" "$ROM" "$VMD" "${3:-8192}" "${4:-}" "${5:-second}"
    sleep 3
    podman ps --filter name="$NAME" --format '{{.Names}} {{.Status}}'
    ;;
  stop)
    podman stop -t 5 "$NAME" >/dev/null 2>&1 || true
    podman rm -f "$NAME" >/dev/null 2>&1 || true
    echo stopped
    ;;
  status)
    podman ps -a --filter name="$NAME" --format '{{.Names}} {{.Status}}'
    podman logs --tail 20 "$NAME" 2>&1 || true
    ;;
  *) echo "usage: hvm.sh init|start ROM [MEM]|stop|status"; exit 2 ;;
esac
