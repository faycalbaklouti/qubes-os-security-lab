#!/bin/bash
# gui-agent-wayland#1 revision f30ef3e7: base f1d8c106, fix f30ef3e7 and the fix reverted (3db1ca6c) compositors in a Fedora 44 qube.
# A GTK3 Wayland app offers a text; dom0 copies it with Ctrl+Shift+C; the dom0 clipboard is compared with the text generated in the qube.
# Cases: writer pauses 500 ms at the buffer-growth points (500 and 32,756 bytes, LD_PRELOAD shim) and a normal writer (30,000 and 60,000 bytes).
source /root/e2e/L2/lib.sh
VM=e2e-rv3wl-src; L2Q=$VM; D=/root/e2e/RV3WL; S=$D/shots; mkdir -p $S
hdr "qubes-gui-agent-wayland#1 revision f30ef3e7 (base, fix, revert)"; echo "boot_id $(cat /proc/sys/kernel/random/boot_id); KSM run=$(cat /sys/kernel/mm/ksm/run)"
gpkgs | head -1
qvm-start -q $VM 2>/dev/null
qvm-run -p -u root --no-gui $VM 'loginctl enable-linger user; loginctl show-user user -p Linger'
echo "qube $VM: template $(qvm-prefs $VM template), $(qvm-run -p --no-gui $VM 'cat /etc/fedora-release; rpm -q qubes-gui-agent gtk3 python3-gobject')"
tar -C $D/wlbin -cf - . | qvm-run -p -u user --no-gui $VM 'rm -rf ~/wl; mkdir -p ~/wl && cd ~/wl && tar -xf - && sha256sum */qubes-compositor */libwlroots.so.11 */libseat.so.1'
qvm-run -p -u user --no-gui $VM 'cat > ~/l2e_clip.py' < $B/harness/l2e_clip.py
qvm-run -p -u user --no-gui $VM 'cat > ~/l2e_wshim.so; sha256sum ~/l2e_wshim.so' < $B/harness/l2e_wshim.so
CASES=${CASES:-"20000:500 40000:32756 30000:0 60000:0"}; ARMS=${ARMS:-"wlbase wlfix wlrevert"}
for CASE in $CASES; do N=${CASE%%:*}; PA=${CASE##*:}; for t in $ARMS; do
  if [ "$PA" = 0 ]; then echo; echo "######## compositor $t, text of $N bytes, normal writer"; SHIM=""
  else echo; echo "######## compositor $t, text of $N bytes, writer pauses 500 ms after $PA bytes"; SHIM="--setenv=LD_PRELOAD=/home/user/l2e_wshim.so --setenv=L2E_PAUSE_AT=$PA"; fi
  qvm-run -p -u root --no-gui $VM 'mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout || { printf "#!/bin/sh\nexit 0\n" > /tmp/stub && chmod +x /tmp/stub && mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout; }; systemctl stop qubes-gui-agent; sleep 1; pkill -u user -f qubes-compositor; pkill -u user -f l2e_clip; sleep 1; systemctl is-active qubes-gui-agent'
  qvm-run -p -q -u user --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 systemd-run --user --unit=rv3-comp-$t-$N --setenv=LD_LIBRARY_PATH=/home/user/wl/$t --working-directory=/home/user/wl/$t /home/user/wl/$t/qubes-compositor --xwayland=false -v info"; sleep 3
  pkill -f "qubes-guid -N $VM "; sleep 1; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1; sleep 4
  echo "   compositor: $(qvm-run -p --no-gui $VM "pgrep -af qubes-compositor | cut -c1-80")"
  WD=$(qvm-run -p --no-gui $VM 'ls /run/user/1000 | grep -E "^wayland-[0-9]+$" | head -1')
  qvm-run -p -q -u user --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 systemd-run --user --quiet --unit=rv3-src-$t-$N --setenv=WAYLAND_DISPLAY=$WD --setenv=GDK_BACKEND=wayland $SHIM python3 /home/user/l2e_clip.py srcbig $N"; sleep 8
  W=$(asuser timeout 5 xdotool search --name L2E-SRC | head -1); echo "   dom0 window for the Wayland app: ${W:-none}; other dialogs on screen: $(asuser timeout 5 xdotool search --onlyvisible --name 'Operation execution' | wc -l)"
  bash $B/shot.sh $S/rv3-$t-$N-$PA-source-window.png
  : > /var/run/qubes/qubes-clipboard.bin; : > /var/run/qubes/qubes-clipboard.bin.source
  asuser timeout 5 xdotool windowactivate --sync $W; sleep 3; asuser timeout 5 xdotool key --clearmodifiers ctrl+shift+c; sleep 6
  F=/var/run/qubes/qubes-clipboard.bin
  echo "   dom0 Qubes clipboard after Ctrl+Shift+C: source=$(cat $F.source 2>/dev/null) size=$(stat -c %s $F) sha256=$(sha256sum < $F | cut -c1-64)"
  echo "   NUL bytes: $(tr -cd '\000' < $F | wc -c); cmp with the text generated in the qube: $(cmp <(qvm-run -p --no-gui $VM "python3 -c 'import sys; n=$N; t=\"\".join(\"l2e-wayland-clipboard-line-%06d\\n\" % i for i in range(n // 34 + 1))[:n]; sys.stdout.write(t)'") $F 2>&1 | head -1 | sed 's|/dev/fd/[0-9]*|expected|')"
  [ "$PA" != 0 ] && echo "   writer: $(qvm-run -p --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 journalctl --user -u rv3-src-$t-$N -o cat --no-pager | grep l2e_wshim | tail -1")"
  echo "   compositor alive: $(qvm-run -p --no-gui $VM 'pgrep -fc qubes-compositor'); compositor log tail:"; qvm-run -p --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 journalctl --user -u rv3-comp-$t-$N -o cat --no-pager | tail -n 8" | sed 's/^/     /'; echo "   app log tail:"; qvm-run -p --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 journalctl --user -u rv3-src-$t-$N -o cat --no-pager | tail -n 3" | sed 's/^/     /'
  echo "   qube system journal since the copy:"; qvm-run -p -u root --no-gui $VM "journalctl -b --since '-15s' -o short-monotonic --no-pager | grep -v -E 'audit|kernel: ' | tail -n 12; free -m | head -2" | sed 's/^/     /'
  bash $B/shot.sh $S/rv3-$t-$N-$PA-after-copy.png
  qvm-run -p -q -u user --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 systemctl --user stop rv3-src-$t-$N rv3-comp-$t-$N"; sleep 1
done
done
[ -n "${DUMPJ:-}" ] && { echo "== user journal"; qvm-run -p --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 journalctl --user -b -o short-monotonic --no-pager | grep -v -E 'pipewire|wireplumber' | tail -n 60"; }
echo; echo "######## restore the qube's X11 GUI agent"
qvm-run -p -u root --no-gui $VM 'umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent; systemctl is-active qubes-gui-agent'
pkill -f "qubes-guid -N $VM "; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1
