#!/bin/bash
set -u
show() { printf '\n[%s]$ %s\n' "$1" "$2"; }
in_dom0() { show dom0 "$1"; bash -c "$1" 2>&1; echo "(exit status $?)"; }
in_qube() { show anon-whonix "$1"; qvm-run -p --no-autostart -u user anon-whonix "$1; echo \"(exit status \$?)\"" 2>&1; }
for i in $(seq 1 30); do grep -q "exit status" /root/u63/step4-after.out 2>/dev/null && break; sleep 2; done
cat /root/u63/step4-after.out
in_dom0 'qvm-prefs anon-whonix template whonix-workstation-18'
in_dom0 'qvm-tags anon-whonix list'
echo
echo "# dom0 policy daemon decisions for anon-whonix during the steps"
journalctl -u qubes-qrexec-policy-daemon --since -8min --no-pager -o short-iso | grep -E 'qubes\.(GetDate|OpenURL).*anon-whonix'
echo
echo "# cleanup (not part of the steps)"
qvm-shutdown --wait anon-whonix; echo "(exit status $?)"
