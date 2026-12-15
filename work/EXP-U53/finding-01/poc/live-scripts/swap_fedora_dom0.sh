#!/bin/bash
set -euo pipefail
exec </dev/null
MODE=${1:?usage: swap_fedora_dom0.sh patched|stock}
log() { echo "[$(date -u +%H:%M:%S)] $*"; }
log "SWAP_FEDORA $MODE boot_id=$(cat /proc/sys/kernel/random/boot_id)"
if [ "$MODE" = patched ]; then
  REL=0.17.5-2.fix.fc44; DIR=/root/e2e-u53/pkg-patched; RPMFLAGS="-Uvh --notriggers"
else
  REL=0.17.5-1.fc44; DIR=/root/e2e-u53/pkg-stock; RPMFLAGS="-Uvh --oldpackage --notriggers"
fi
for vm in e2e-exp-u53-persist e2e-exp-u53-dvm; do
  qvm-shutdown --wait --timeout 300 "$vm" 2>/dev/null || true
done
qvm-check --running fedora-44-xfce >/dev/null 2>&1 || qvm-start fedora-44-xfce
qvm-run -p -u root fedora-44-xfce 'cat > /tmp/persist.rpm' < "$DIR/qubes-split-browser-$REL.noarch.rpm"
qvm-run -p -u root fedora-44-xfce 'cat > /tmp/disp.rpm' < "$DIR/qubes-split-browser-disp-$REL.noarch.rpm"
qvm-run -p -u root fedora-44-xfce "set -e; rpm $RPMFLAGS /tmp/persist.rpm /tmp/disp.rpm; rm -f /tmp/persist.rpm /tmp/disp.rpm; rpm -q qubes-split-browser qubes-split-browser-disp; rpm -V qubes-split-browser qubes-split-browser-disp && echo RPM_V_CLEAN; sha256sum /usr/bin/split-browser /usr/bin/split-browser-bookmark /usr/bin/split-browser-login /usr/share/split-browser-disp/firefox/sb.js; grep -n Principal /usr/share/split-browser-disp/firefox/sb.js; sync"
qvm-shutdown --wait --timeout 900 fedora-44-xfce
log "SWAP_FEDORA_${MODE}_DONE"
