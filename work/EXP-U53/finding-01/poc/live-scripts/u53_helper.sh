#!/bin/bash
set -euo pipefail
VM=/srv/e2e/u53/vm
MUX="$VM/mux.sock"

ensure_mux() {
  if [ -S "$MUX" ] && ssh -F /dev/null -S "$MUX" -O check root@dom0 >/dev/null 2>&1; then
    return 0
  fi
  rm -f "$MUX"
  ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -o ServerAliveInterval=15 -o ServerAliveCountMax=4 \
    -i /srv/e2e/lab1/vm/mux/id_ed25519 \
    -o ProxyCommand="/srv/e2e/scripts/mux/serial-proxy.py $VM/dom0-ssh.sock" \
    -M -N -f -S "$MUX" root@dom0
}

dom0_ssh() {
  ensure_mux
  ssh -F /dev/null -o BatchMode=yes -S "$MUX" root@dom0 "$@"
}

dom0_put() {
  ensure_mux
  local src=$1 dst=$2
  scp -q -F /dev/null -o BatchMode=yes -o ControlPath="$MUX" "$src" "root@dom0:$dst"
}

dom0_shot() {
  local out_png=$1
  local ppm="${out_png%.png}.ppm"
  python3 /srv/e2e/scripts/qmp.py u53 screendump "$ppm" >/dev/null
  python3 - "$ppm" "$out_png" <<'PY'
import sys
from PIL import Image
im = Image.open(sys.argv[1])
im.save(sys.argv[2])
print(f"SHOT {sys.argv[2]} size={im.size} colors={len(set(im.getdata()))}")
PY
  rm -f "$ppm"
}
