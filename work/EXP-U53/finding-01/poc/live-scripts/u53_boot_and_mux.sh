#!/bin/bash
set -euo pipefail
LAB=u53
VM=/srv/e2e/$LAB/vm
LAB_SMP=6 LAB_MEM=14336 /srv/e2e/scripts/boot-lab.sh "$LAB"
PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py "$VM/hvc1.sock" \
  "mkdir -p -m 700 /root/.ssh && grep -qxF '$PUBKEY' /root/.ssh/authorized_keys 2>/dev/null || echo '$PUBKEY' >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys && systemctl start sshd && echo SSHD_UP" \
  60

source /srv/e2e/u53/u53_helper.sh
dom0_ssh 'echo "MUX_READY host=$(hostname) boot=$(cat /proc/sys/kernel/random/boot_id)"'

if ! dom0_ssh 'pgrep -x xfce4-panel >/dev/null'; then
  python3 /srv/e2e/scripts/qmp.py u53 type 'qubeslab\n'
  for i in $(seq 1 30); do
    if dom0_ssh 'pgrep -x xfce4-panel >/dev/null'; then
      echo "XFCE_UP after ${i}s"
      break
    fi
    sleep 1
  done
fi

dom0_ssh '
  qvm-shutdown --wait --timeout 40 sys-usb 2>/dev/null || qvm-kill sys-usb 2>/dev/null || true
  qvm-prefs sys-usb autostart false 2>/dev/null || true
  qvm-prefs sys-whonix autostart false 2>/dev/null || true
  qvm-run -p -u root sys-net "ethtool -K eth0 sg off 2>/dev/null || true" || true
  pkill -x xfce4-screensaver 2>/dev/null || true
  pkill -x xscreensaver 2>/dev/null || true
  pkill -x light-locker 2>/dev/null || true
  PID=$(pgrep -x xfce4-panel | head -1 || true)
  if [ -n "$PID" ]; then
    XA=$(tr "\0" "\n" < /proc/$PID/environ | grep "^XAUTHORITY=" | head -1 | cut -d= -f2-)
    sudo -u user env DISPLAY=:0 ${XA:+XAUTHORITY="$XA"} xset s off -dpms || true
  fi
  mkdir -p /root/e2e-u53/pkg-stock /root/e2e-u53/pkg-patched
'

for f in /srv/e2e/u53/*.rpm /srv/e2e/u53/*.deb /srv/e2e/u53/mn.py /srv/e2e/u53/inspect_tabs.js; do
  bn=$(basename "$f")
  case "$bn" in
    *.rpm|*.deb) dom0_put "$f" "/root/e2e-u53/pkg-stock/$bn" ;;
    *) dom0_put "$f" "/root/e2e-u53/$bn" ;;
  esac
done

dom0_ssh 'ls -lh /root/e2e-u53 /root/e2e-u53/pkg-stock; echo U53_ALL_READY'
