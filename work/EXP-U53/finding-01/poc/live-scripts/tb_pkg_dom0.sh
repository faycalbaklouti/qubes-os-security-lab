#!/bin/bash
set -uo pipefail
exec </dev/null
MODE=${1:?usage: tb_pkg_dom0.sh stock|patched}
log() { echo "[$(date -u +%H:%M:%S)] $*"; }
if [ "$MODE" = patched ]; then DEB=/root/e2e-u53/pkg-patched/qubes-split-browser-disp_0.17.5-2.fix_all.deb; else DEB=/root/e2e-u53/pkg-stock/qubes-split-browser-disp_0.17.5-1_all.deb; fi
log "TB_PKG $MODE boot_id=$(cat /proc/sys/kernel/random/boot_id)"
qvm-check --running e2e-exp-u53-persist >/dev/null 2>&1 && qvm-run -p -u user e2e-exp-u53-persist "pkill -f /usr/bin/split-browser; pkill -f 'qrexec-client-vm -T'; pkill -x rofi; rm -f /run/split-browser/cmd-*; true"
for d in $(xl list | awk 'NR>1 && $1 ~ /^disp[0-9]+$/ {print $1}'); do qvm-kill "$d"; done
qvm-shutdown --wait --timeout 300 e2e-exp-u53-tb-dvm 2>/dev/null || true
log "STEP whonix-workstation-18: dpkg -i --no-triggers $(basename $DEB)"
qvm-check --running whonix-workstation-18 >/dev/null 2>&1 || qvm-start whonix-workstation-18
qvm-run -p -u root whonix-workstation-18 'cat > /tmp/disp.deb' < "$DEB"
qvm-run -p -u root whonix-workstation-18 'set -e; dpkg -i --no-triggers /tmp/disp.deb; rm -f /tmp/disp.deb; dpkg -l qubes-split-browser-disp | grep "^ii"; sha256sum /usr/share/split-browser-disp/firefox/sb.js; grep -n Principal /usr/share/split-browser-disp/firefox/sb.js; ls -la /etc/split-browser-disp/ /usr/share/split-browser-disp/firefox/; sync'
qvm-shutdown --wait --timeout 900 whonix-workstation-18
log "STEP e2e-exp-u53-tb-dvm: remove the /usr/local overlay, keep the observation config"
qvm-start e2e-exp-u53-tb-dvm
qvm-run -p -u root e2e-exp-u53-tb-dvm 'rm -rf /usr/local/share/split-browser-disp /usr/local/etc/qubes-rpc/split-browser-disp /usr/local/lib/tmpfiles.d/split-browser-disp.conf; find /usr/local/etc/split-browser-disp -mindepth 1 ! -name 99-e2e-marionette.bash -delete; sed -i "/split-browser-disp.conf/d" /rw/config/rc.local; ls -la /usr/local/etc/split-browser-disp/ /usr/local/etc/qubes-rpc/ 2>&1; cat /rw/config/rc.local; sync'
qvm-shutdown --wait --timeout 600 e2e-exp-u53-tb-dvm
log "TB_PKG_${MODE}_DONE"
