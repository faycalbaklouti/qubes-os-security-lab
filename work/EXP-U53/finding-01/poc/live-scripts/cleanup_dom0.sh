#!/bin/bash
set -uo pipefail
exec </dev/null
for q in e2e-exp-u53-persist e2e-exp-u53-persist2; do
  qvm-check --running "$q" >/dev/null 2>&1 && qvm-run -p -u user "$q" "pkill -f /usr/bin/split-browser; pkill -f 'qrexec-client-vm -T'; pkill -x rofi; rm -f /run/split-browser/cmd-*; true"
done
for d in $(xl list | awk 'NR>1 && $1 ~ /^disp/ {print $1}'); do qvm-kill "$d"; done
qvm-shutdown --wait --timeout 300 e2e-exp-u53-persist2 || true
qvm-start e2e-exp-u53-tb-dvm
qvm-run -p -u root e2e-exp-u53-tb-dvm 'chmod -R a+rX /usr/local/share/split-browser-disp /usr/local/etc/split-browser-disp /usr/local/etc/qubes-rpc /usr/local/lib/tmpfiles.d; ls -la /usr/local/etc/split-browser-disp/ /usr/local/etc/qubes-rpc/ /usr/local/share/split-browser-disp/firefox/; sync'
qvm-shutdown --wait --timeout 600 e2e-exp-u53-tb-dvm
xl list
echo CLEANUP_DONE
