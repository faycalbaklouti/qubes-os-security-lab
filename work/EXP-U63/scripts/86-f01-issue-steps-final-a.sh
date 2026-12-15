#!/bin/bash
set -u
show() { printf '\n[%s]$ %s\n' "$1" "$2"; }
in_dom0() { show dom0 "$1"; bash -c "$1" 2>&1; echo "(exit status $?)"; }
in_qube() { show anon-whonix "$1"; qvm-run -p --no-autostart -u user anon-whonix "$1; echo \"(exit status \$?)\"" 2>&1; }
echo "# steps 1-7 of the issue; in-qube commands run with qvm-run -p from dom0, stdin from /dev/null; $(date -u +%FT%TZ)"
in_dom0 'qvm-start anon-whonix'
in_dom0 'qvm-tags anon-whonix list'
in_qube 'qrexec-client-vm @default qubes.GetDate'
in_qube 'qvm-open-in-vm personal https://example.org'
in_dom0 'qvm-prefs anon-whonix template fedora-44-xfce'
in_dom0 'qvm-prefs anon-whonix active_template'
in_dom0 'qvm-tags anon-whonix list'
in_qube 'qrexec-client-vm @default qubes.GetDate'
show anon-whonix 'qvm-open-in-vm personal https://example.org'
rm -f /root/u63/step4-after.out
setsid nohup bash /root/u63/bg-open.sh < /dev/null > /dev/null 2>&1 &
sleep 15
echo "(still waiting after 15 s; dom0 shows $(sudo -u user env DISPLAY=:0 xdotool search --onlyvisible --name 'Operation execution' 2>/dev/null | wc -l) 'Operation execution' prompt)"
