#!/bin/bash
set -u
show() { printf '\n[%s]$ %s\n' "$1" "$2"; }
in_dom0() { show dom0 "$1"; bash -c "$1" 2>&1; echo "(exit status $?)"; }
in_qube() { show anon-whonix "$1"; qvm-run -p --no-autostart -u user anon-whonix "$1; echo \"(exit status \$?)\"" 2>&1; }
echo "# issue steps run as written, $(date -u +%FT%TZ), boot_id $(cat /proc/sys/kernel/random/boot_id); in-qube commands run with qvm-run -p from dom0, stdin from /dev/null"
rpm -q qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure
in_dom0 'qvm-start anon-whonix'
in_qube 'qrexec-client-vm @default qubes.GetDate'
in_qube 'qvm-open-in-vm personal https://example.org'
in_dom0 'qvm-tags anon-whonix list'
in_dom0 'qvm-prefs anon-whonix template fedora-44-xfce'
in_dom0 'qvm-prefs anon-whonix active_template'
in_dom0 'qvm-tags anon-whonix list'
in_qube 'qrexec-client-vm @default qubes.GetDate'
( sleep 15; sudo -u user env DISPLAY=:0 xdotool search --onlyvisible --name 'Operation execution' > /root/u63/prompt-windows.txt 2>&1; sudo -u user env DISPLAY=:0 xdotool search --onlyvisible --name 'Operation execution' windowactivate --sync key Escape ) &
in_qube 'qvm-open-in-vm personal https://example.org'
wait
echo "(prompt windows seen before Cancel: $(wc -l < /root/u63/prompt-windows.txt))"
in_dom0 'qvm-prefs anon-whonix template whonix-workstation-18'
in_dom0 'qvm-tags anon-whonix list'
in_dom0 'qvm-shutdown --wait anon-whonix'
