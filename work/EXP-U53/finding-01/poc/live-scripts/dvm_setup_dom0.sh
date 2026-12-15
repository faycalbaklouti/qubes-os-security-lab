#!/bin/bash
set -euo pipefail
exec </dev/null
log() { echo "[$(date -u +%H:%M:%S)] $*"; }
start() { qvm-check --running "$1" >/dev/null 2>&1 || qvm-start "$1"; }
log "DVM_SETUP boot_id=$(cat /proc/sys/kernel/random/boot_id)"

MARIONETTE='mkdir -p /usr/local/etc/split-browser-disp && printf "export MOZ_MARIONETTE=1 MOZ_REMOTE_ALLOW_SYSTEM_ACCESS=1\n" > /usr/local/etc/split-browser-disp/99-e2e-marionette.bash && ls -la /usr/local/etc/split-browser-disp/'

log "STEP e2e-exp-u53-dvm (Firefox, fedora-44-xfce)"
start e2e-exp-u53-dvm
qvm-run -p -u root e2e-exp-u53-dvm "$MARIONETTE && rpm -q firefox qubes-split-browser-disp xdotool socat && ls -la /etc/split-browser-disp/ && sync"
qvm-shutdown --wait --timeout 600 e2e-exp-u53-dvm

log "STEP e2e-exp-u53-esr-dvm (Firefox ESR, debian-13-xfce)"
start e2e-exp-u53-esr-dvm
qvm-run -p -u root e2e-exp-u53-esr-dvm "$MARIONETTE && cp /etc/split-browser-disp/22-firefox.bash.EXAMPLE /usr/local/etc/split-browser-disp/22-firefox.bash && cat /usr/local/etc/split-browser-disp/22-firefox.bash && dpkg -l qubes-split-browser-disp firefox-esr xdotool socat | grep '^ii' && firefox --version && sync"
qvm-shutdown --wait --timeout 600 e2e-exp-u53-esr-dvm

log "STEP e2e-exp-u53-tb-dvm (Tor Browser, whonix-workstation-18)"
start e2e-exp-u53-tb-dvm
qvm-run -p -u root e2e-exp-u53-tb-dvm "$MARIONETTE"
qvm-run -p -u user e2e-exp-u53-tb-dvm 'rm -rf ~/sb-src && mkdir -p ~/sb-src && tar -C ~/sb-src -x' < /root/e2e-u53/vm-stock.tar
qvm-run -p -u root e2e-exp-u53-tb-dvm 'set -e; make -C /home/user/sb-src/vm install-disp PREFIX=/usr/local DESTDIR=/; grep -q split-browser-disp /rw/config/rc.local 2>/dev/null || echo "systemd-tmpfiles --create /usr/local/lib/tmpfiles.d/split-browser-disp.conf" >> /rw/config/rc.local; chmod +x /rw/config/rc.local; systemd-tmpfiles --create /usr/local/lib/tmpfiles.d/split-browser-disp.conf; ls -la /usr/local/etc/split-browser-disp/ /usr/local/etc/qubes-rpc/; sha256sum /usr/local/share/split-browser-disp/firefox/sb.js; grep -n Principal /usr/local/share/split-browser-disp/firefox/sb.js'
qvm-run -p -u user e2e-exp-u53-tb-dvm 'set -e; if [ ! -x ~/.tb/tor-browser/Browser/start-tor-browser ]; then mkdir -p ~/.tb; cp -a /var/cache/tb-binary/.tb/tor-browser ~/.tb/tor-browser; fi; ls -la ~/.tb/tor-browser/Browser/start-tor-browser; grep -E "^(Name|Version|BuildID)=" ~/.tb/tor-browser/Browser/application.ini || true; cat ~/.tb/tor-browser/Browser/tbb_version.json 2>/dev/null || true; command -v xdotool socat python3 || true'
qvm-run -p -u root e2e-exp-u53-tb-dvm 'sync'
qvm-shutdown --wait --timeout 600 e2e-exp-u53-tb-dvm

log "SETUP_ALL_DONE"
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM | grep e2e-exp-u53
