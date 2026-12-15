#!/bin/bash
set -euo pipefail
ARM="${1:?usage: run-arm.sh <base|pr|rev>}"
TPL="e2e-v49-t$ARM"
S="/root/e2e-pr49/stage"
R="qubes-libvchan-xen-4.2.8-1.fc41.v49${ARM}.x86_64.rpm"
D0=/srv/e2e/LAB/d0
LOG="/srv/e2e/LAB/arm-$ARM.log"

exec > >(tee "$LOG") 2>&1
echo "=== KVM host of the nested lab: boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) qemu_mem_merge=on arm=$ARM start $(date -u +%FT%TZ)"

shot() {
  local name=$1
  /srv/e2e/scripts/qmp.py LAB screendump "/srv/e2e/LAB/$name.ppm" >/dev/null 2>&1 || { echo "SCREENSHOT_FAILED $name"; return; }
  python3 -c "from PIL import Image; im=Image.open('/srv/e2e/LAB/$name.ppm'); im.save('/srv/e2e/LAB/$name.png'); print('SCREENSHOT_SAVED $name.png', im.size)" 2>&1 || true
}

relay() {
  while IFS= read -r line; do
    printf '%s\n' "$line"
    case "$line" in
      *"VM_GUI_WINDOW_OPEN_FOR_SCREENSHOT tag="*) shot "gui-$ARM-vm-${line##*tag=}" ;;
      *"GUI_WINDOW_OPEN_FOR_SCREENSHOT"*) shot "gui-$ARM-dom0" ;;
    esac
  done
}

"$D0" bash -s <<EOF
set -euo pipefail
mkdir -p /root/e2e
flock /root/e2e/LOCK bash -c '
  echo "\$(date -u +%FT%TZ) START pr49-test arm=$ARM pkg=$R" >> /root/e2e/SWAP.log
  echo "dom0 before: \$(rpm -q qubes-libvchan-xen)"
  rpm -Uvh --oldpackage --replacepkgs --noscripts --notriggers "$S/$R"
  echo "dom0 after: \$(rpm -q qubes-libvchan-xen)"
  rpm -V qubes-libvchan-xen && echo "dom0 rpm -V clean"
  sha256sum /usr/lib64/libvchan-xen.so.1
'
EOF

"$D0" "/root/e2e-pr49/run-dom0-arm.sh $ARM" | relay

"$D0" "/root/e2e-pr49/run-vm-arm.sh $ARM $TPL" | relay

"$D0" bash -s <<EOF
flock /root/e2e/LOCK bash -c 'echo "\$(date -u +%FT%TZ) END pr49-test arm=$ARM pkg=$R" >> /root/e2e/SWAP.log'
EOF
echo "=== ARM $ARM DONE $(date -u +%FT%TZ)"
