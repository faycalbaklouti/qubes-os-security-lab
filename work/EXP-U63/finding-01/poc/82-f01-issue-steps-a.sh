#!/bin/bash
set -u
show() { printf '\n[%s]$ %s\n' "$1" "$2"; }
in_dom0() { show dom0 "$1"; bash -c "$1" 2>&1; echo "(exit status $?)"; }
in_qube() { show anon-whonix "$1"; qvm-run -p --no-autostart -u user anon-whonix "$1; echo \"(exit status \$?)\"" 2>&1; }
echo "# issue steps 1-7 run as written, $(date -u +%FT%TZ); in-qube commands run with qvm-run -p from dom0, stdin from /dev/null"
rpm -q qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure
in_dom0 'qvm-start anon-whonix'
in_qube 'qrexec-client-vm @default qubes.GetDate'
in_qube 'qvm-open-in-vm personal https://example.org'
in_dom0 'qvm-tags anon-whonix list'
in_dom0 'qvm-prefs anon-whonix template fedora-44-xfce'
in_dom0 'qvm-prefs anon-whonix active_template'
in_dom0 'qvm-tags anon-whonix list'
in_qube 'qrexec-client-vm @default qubes.GetDate'
show anon-whonix 'qvm-open-in-vm personal https://example.org'
rm -f /root/u63/step3-after.out
setsid nohup bash -c "qvm-run -p --no-autostart -u user anon-whonix 'qvm-open-in-vm personal https://example.org; echo \"(exit status \\\$?)\"' > /root/u63/step3-after.out 2>&1" < /dev/null > /dev/null 2>&1 &
sleep 15
echo "(the command is now waiting; dom0 shows $(sudo -u user env DISPLAY=:0 xdotool search --onlyvisible --name 'Operation execution' 2>/dev/null | wc -l) 'Operation execution' prompt(s); Cancel is pressed next)"
