#!/bin/bash
set -u
show() { printf '\n[%s]$ %s\n' "$1" "$2"; }
in_dom0() { show dom0 "$1"; bash -c "$1" 2>&1; echo "(exit status $?)"; }
in_qube() { show anon-whonix "$1"; qvm-run -p --no-autostart -u user anon-whonix "$1; echo \"(exit status \$?)\"" 2>&1; }
for i in $(seq 1 30); do grep -q "exit status" /root/u63/step3-after.out 2>/dev/null && break; sleep 2; done
cat /root/u63/step3-after.out
in_dom0 'qvm-prefs anon-whonix template whonix-workstation-18'
in_dom0 'qvm-tags anon-whonix list'
in_dom0 'qvm-shutdown --wait anon-whonix'
journalctl -u qubes-qrexec-policy-daemon --since -10min --no-pager -o cat | grep -E 'qubes.(GetDate|OpenURL).*anon-whonix' | tail -6
