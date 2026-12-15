#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U42/scratch
VM=$W/vm
L=$W/logs
stop_vm() {
  if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
    python3 "$W/bin/u42-qmp.py" "$VM/qmp.sock" quit >/dev/null 2>&1 || kill "$(cat "$VM/qemu.pid")" 2>/dev/null || true
    for _ in $(seq 1 20); do kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null || break; sleep 1; done
  fi
}

for mode in oemdrv notoem; do
  echo "=== WAVE4B: UEFI ISO $mode ==="
  stop_vm
  WORK=$W MODE=$mode S3=off LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-iso.sh"
  sleep 14
  python3 "$W/bin/u42-qmp.py" "$VM/qmp.sock" screendump "$L/10-$mode-grub.ppm" >/dev/null 2>&1 || true
  python3 -c "from PIL import Image; Image.open('$L/10-$mode-grub.ppm').save('$L/10-$mode-grub.png')" 2>/dev/null || true
  python3 "$W/bin/u42-qmp.py" "$VM/qmp.sock" keys up ret >/dev/null
  for i in $(seq 1 20); do
    sleep 5
    if grep -q "U42-UEFI-OEMDRV-KS" "$VM/com1.log" 2>/dev/null && grep -q "U42-UEFI-OEMDRV-DD" "$VM/com1.log" 2>/dev/null; then
      echo "$mode: BOTH MARKERS SEEN at $((i*5))s"
      sleep 5
      break
    fi
  done
  python3 "$W/bin/u42-qmp.py" "$VM/qmp.sock" screendump "$L/10-$mode-screen.ppm" >/dev/null 2>&1 || true
  python3 -c "from PIL import Image; Image.open('$L/10-$mode-screen.ppm').save('$L/10-$mode-screen.png')" 2>/dev/null || true
  cp "$VM/com1.log" "$L/10-$mode-com1.log"
  echo "--- $mode markers ---"
  tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|U42-UEFI-OEMDRV' || echo "(none)"
  stop_vm
done
echo "WAVE4B_DONE"
