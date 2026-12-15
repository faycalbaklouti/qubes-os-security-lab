#!/bin/bash
# gui-agent-wayland#1: clipboard read in qubes-compositor. Base f1d8c106 vs PR 5f471721 compositor in a Fedora 44 qube,
# GTK3 Wayland app offers a 120000-byte text, dom0 Ctrl+Shift+C copies it into the Qubes clipboard; compare bytes
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-wl"
VM=e2e-l2-wl; S=$B/shots/wl1; mkdir -p $S
hdr "qubes-gui-agent-wayland#1 head 5f4717219b39"
gpkgs | head -1
qvm-start -q $VM 2>/dev/null
tar -C $B/wlbin -cf - . | qvm-run -p -u user --no-gui $VM 'rm -rf ~/wl; mkdir -p ~/wl && cd ~/wl && tar -xf - && sha256sum */qubes-compositor */libwlroots.so.11'
qvm-run -p -u user --no-gui $VM 'cat > ~/l2e_clip.py' < $B/harness/l2e_clip.py
for t in wlbase wlpr1; do
  echo; echo "######## compositor $t"
  qvm-run -p -u root --no-gui $VM 'mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout || { printf "#!/bin/sh\nexit 0\n" > /tmp/stub && chmod +x /tmp/stub && mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout; }; systemctl stop qubes-gui-agent; sleep 1; pkill -u user -f qubes-compositor; pkill -u user -f l2e_clip; sleep 1; systemctl is-active qubes-gui-agent'
  qvm-run -p -q -u user --no-gui $VM "(cd ~/wl/$t && XDG_RUNTIME_DIR=/run/user/1000 LD_LIBRARY_PATH=. nohup ./qubes-compositor --xwayland=false -v info > /tmp/comp-$t.log 2>&1 < /dev/null &)"; sleep 3
  pkill -f "qubes-guid -N $VM "; sleep 1; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1; sleep 4
  echo "   compositor: $(qvm-run -p --no-gui $VM "pgrep -af qubes-compositor | cut -c1-80; ls /run/user/1000 | grep wayland | tr '\n' ' '")"
  WD=$(qvm-run -p --no-gui $VM 'ls /run/user/1000 | grep -E "^wayland-[0-9]+$" | head -1')
  qvm-run -p -q -u user --no-gui $VM "(XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=$WD GDK_BACKEND=wayland nohup python3 ~/l2e_clip.py srcbig 120000 > /tmp/src-$t.log 2>&1 < /dev/null &)"; sleep 8
  EXP=$(qvm-run -p --no-gui $VM "cat /tmp/src-$t.log"); echo "   source app: $EXP"
  W=$(asuser timeout 5 xdotool search --name L2E-SRC | head -1); echo "   dom0 window for the Wayland app: ${W:-none}"
  bash $B/shot.sh $S/wl1-$t-source-window.png
  asuser timeout 5 xdotool windowactivate --sync $W; sleep 0.5; asuser timeout 5 xdotool key --window $W ctrl+shift+c; sleep 6
  F=/var/run/qubes/qubes-clipboard.bin
  echo "   dom0 Qubes clipboard after Ctrl+Shift+C: source=$(cat $F.source 2>/dev/null) size=$(stat -c %s $F) sha256=$(sha256sum < $F | cut -c1-64)"
  echo "   expected sha256 from the app:                              $(echo "$EXP" | grep -o 'sha256=[0-9a-f]*' | cut -d= -f2)"
  echo "   bytes that are not part of the expected text pattern: $(tr -d 'l2e-waynd\ncbpori0123456789' < $F | wc -c); NUL bytes: $(tr -cd '\000' < $F | wc -c); first difference: $(cmp <(qvm-run -p --no-gui $VM "python3 -c 'import sys; n=120000; t=\"\".join(\"l2e-wayland-clipboard-line-%06d\\n\" % i for i in range(n // 34 + 1))[:n]; sys.stdout.write(t)'") $F 2>&1 | head -1)"
  echo "   compositor alive: $(qvm-run -p --no-gui $VM 'pgrep -fc qubes-compositor'); compositor log tail:"; qvm-run -p --no-gui $VM "tail -n 4 /tmp/comp-$t.log" | sed 's/^/     /'
  bash $B/shot.sh $S/wl1-$t-after-copy.png
  qvm-run -p -q -u user --no-gui $VM 'pkill -f l2e_clip; pkill -f qubes-compositor'; sleep 1
done
echo; echo "######## restore the qube's X11 GUI agent"
qvm-run -p -u root --no-gui $VM 'umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent; systemctl is-active qubes-gui-agent'
pkill -f "qubes-guid -N $VM "; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1
qvm-shutdown --wait $VM; echo "$VM shut down"
