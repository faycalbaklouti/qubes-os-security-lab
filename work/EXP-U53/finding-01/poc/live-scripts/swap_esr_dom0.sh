#!/bin/bash
set -euo pipefail
exec </dev/null
MODE=${1:?usage: swap_esr_dom0.sh patched|stock}
D=e2e-exp-u53-esr-dvm
echo "[$(date -u +%H:%M:%S)] SWAP_ESR $MODE boot_id=$(cat /proc/sys/kernel/random/boot_id)"
qvm-shutdown --wait --timeout 300 "$D" 2>/dev/null || true
qvm-start "$D"
if [ "$MODE" = patched ]; then
  qvm-run -p -u user "$D" 'rm -rf ~/sb-src && mkdir -p ~/sb-src && tar -C ~/sb-src -x' < /root/e2e-u53/vm-patched.tar
  qvm-run -p -u root "$D" 'install -D -m 644 /home/user/sb-src/vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js /usr/local/share/split-browser-disp/firefox/sb.js && sha256sum /usr/local/share/split-browser-disp/firefox/sb.js && grep -n Principal /usr/local/share/split-browser-disp/firefox/sb.js; sync'
else
  qvm-run -p -u root "$D" 'rm -rf /usr/local/share/split-browser-disp; sha256sum /usr/share/split-browser-disp/firefox/sb.js; grep -n Principal /usr/share/split-browser-disp/firefox/sb.js; sync'
fi
qvm-shutdown --wait --timeout 600 "$D"
echo "[$(date -u +%H:%M:%S)] SWAP_ESR_${MODE}_DONE"
