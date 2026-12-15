#!/bin/bash
# gui-agent-wayland#1: clipboard read in qubes-compositor. Base f1d8c106 vs PR 5f471721 compositor in a Fedora 44 qube,
# GTK3 Wayland app offers a 30000- or 60000-byte text (under the 65000-byte protocol limit), dom0 Ctrl+Shift+C copies it into the Qubes clipboard; compare bytes
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-wl"
VM=e2e-l2-wl; S=$B/shots/wl2; mkdir -p $S
hdr "qubes-gui-agent-wayland#1 head 5f4717219b39 (run 2: writer pauses at the buffer-growth points)"; cat /proc/sys/kernel/random/boot_id
gpkgs | head -1
qvm-start -q $VM 2>/dev/null
tar -C $B/wlbin -cf - . | qvm-run -p -u user --no-gui $VM 'rm -rf ~/wl; mkdir -p ~/wl && cd ~/wl && tar -xf - && sha256sum */qubes-compositor */libwlroots.so.11'
qvm-run -p -u user --no-gui $VM 'cat > ~/l2e_clip.py' < $B/harness/l2e_clip.py
qvm-run -p -u user --no-gui $VM 'cat > ~/l2e_wshim.so; sha256sum ~/l2e_wshim.so' < $B/harness/l2e_wshim.so
for CASE in "20000 500" "40000 32756"; do read N PA <<< "$CASE"; for t in wlbase wlpr1; do
  echo; echo "######## compositor $t, text of $N bytes, writer pauses 500 ms after $PA bytes"
  qvm-run -p -u root --no-gui $VM 'mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout || { printf "#!/bin/sh\nexit 0\n" > /tmp/stub && chmod +x /tmp/stub && mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout; }; systemctl stop qubes-gui-agent; sleep 1; pkill -u user -f qubes-compositor; pkill -u user -f l2e_clip; sleep 1; systemctl is-active qubes-gui-agent'
  qvm-run -p -q -u user --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 systemd-run --user --quiet --unit=l2e-comp-$t --setenv=LD_LIBRARY_PATH=/home/user/wl/$t --working-directory=/home/user/wl/$t /home/user/wl/$t/qubes-compositor --xwayland=false -v info"; sleep 3
  pkill -f "qubes-guid -N $VM "; sleep 1; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1; sleep 4
  echo "   compositor: $(qvm-run -p --no-gui $VM "pgrep -af qubes-compositor | cut -c1-80; ls /run/user/1000 | grep wayland | tr '\n' ' '")"
  WD=$(qvm-run -p --no-gui $VM 'ls /run/user/1000 | grep -E "^wayland-[0-9]+$" | head -1')
  qvm-run -p -q -u user --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 systemd-run --user --quiet --unit=l2e-src-$t --setenv=WAYLAND_DISPLAY=$WD --setenv=GDK_BACKEND=wayland --setenv=LD_PRELOAD=/home/user/l2e_wshim.so --setenv=L2E_PAUSE_AT=$PA python3 /home/user/l2e_clip.py srcbig $N"; sleep 8
  EXP=$(qvm-run -p --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 journalctl --user -u l2e-src-$t -o cat --no-pager | grep SRC | tail -1"); echo "   source app: $EXP"
  W=$(asuser timeout 5 xdotool search --name L2E-SRC | head -1); echo "   dom0 window for the Wayland app: ${W:-none}"
  bash $B/shot.sh $S/wl2-$t-$N-$PA-source-window.png
  asuser timeout 5 xdotool windowactivate --sync $W; sleep 3; echo "   app: $(qvm-run -p --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 journalctl --user -u l2e-src-$t -o cat --no-pager | grep -c 'set again'") clipboard set(s) after focus-in"; asuser timeout 5 xdotool key --clearmodifiers ctrl+shift+c; sleep 6
  F=/var/run/qubes/qubes-clipboard.bin
  echo "   dom0 Qubes clipboard after Ctrl+Shift+C: source=$(cat $F.source 2>/dev/null) size=$(stat -c %s $F) sha256=$(sha256sum < $F | cut -c1-64)"
  echo "   expected sha256 from the app:                              $(echo "$EXP" | grep -o 'sha256=[0-9a-f]*' | cut -d= -f2)"
  echo "   bytes that are not part of the expected text pattern: $(tr -d 'l2e-waynd\ncbpori0123456789' < $F | wc -c); NUL bytes: $(tr -cd '\000' < $F | wc -c); first difference: $(cmp <(qvm-run -p --no-gui $VM "python3 -c 'import sys; n=$N; t=\"\".join(\"l2e-wayland-clipboard-line-%06d\\n\" % i for i in range(n // 34 + 1))[:n]; sys.stdout.write(t)'") $F 2>&1 | head -1)"
  echo "   writer: $(qvm-run -p --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 journalctl --user -u l2e-src-$t -o cat --no-pager | grep l2e_wshim | tail -2 | tr '\n' ' '")"
  echo "   first 16 bytes after byte $PA in the dom0 clipboard: $(dd if=$F bs=1 skip=$PA count=16 2>/dev/null | od -An -tx1 | tr -s ' ')"
  echo "   compositor alive: $(qvm-run -p --no-gui $VM 'pgrep -fc qubes-compositor'); compositor log tail:"; qvm-run -p --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 journalctl --user -u l2e-comp-$t -o cat --no-pager | tail -n 12" | sed 's/^/     /'
  bash $B/shot.sh $S/wl2-$t-$N-$PA-after-copy.png
  qvm-run -p -q -u user --no-gui $VM "XDG_RUNTIME_DIR=/run/user/1000 systemctl --user stop l2e-src-$t l2e-comp-$t"; sleep 1
done
done
echo; echo "######## restore the qube's X11 GUI agent"
qvm-run -p -u root --no-gui $VM 'umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent; systemctl is-active qubes-gui-agent'
pkill -f "qubes-guid -N $VM "; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1
qvm-shutdown --wait $VM; echo "$VM shut down"
