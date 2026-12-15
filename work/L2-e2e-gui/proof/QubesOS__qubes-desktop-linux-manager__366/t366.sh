#!/bin/bash
# #366 qui-devices markup escaping: official 4.3.26 RPM vs 4.3.26 + PR commit RPM, real dom0 tray menu on :0
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-usb"
VM=e2e-l2-usb; S=$B/shots/366; mkdir -p $S
hdr "qubes-desktop-linux-manager#366 head cc17bfb885d1 (backported onto v4.3.26 as ef2a822e)"
qvm-start $VM 2>/dev/null
qvm-run -p -u root --no-gui $VM 'qubesdb-write "/qubes-usb-devices/1-9/desc" "dead:beef <span\x20foreground=\"red\"\x20size=\"xx-large\"><b>FAKE\x20DOM0</b></span>\x20&amp;\x20\"USB\" Disk SER123" "/qubes-usb-devices/1-9/usb-ver" "2" "/qubes-usb-devices/1-9/interfaces" ":080650:" /qubes-usb-devices ""; truncate -s 64M /root/l2e.img; losetup -f --show /root/l2e.img; qubesdb-multiread /qubes-usb-devices/'
sleep 3; qvm-device usb list | grep $VM; qvm-device block list | grep $VM
U="runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000"
menu_shots(){ # $1 tag
  $U systemctl --user daemon-reload; $U systemctl --user restart qubes-widget@qui-devices.service; sleep 15
  echo "   widget: $($U systemctl --user is-active qubes-widget@qui-devices.service) pid $(pgrep -u user -f 'python3 /usr/bin/qui-devices')"
  for try in 1 2 3; do
    I=$(asuser timeout 5 xdotool search --class qui-devices | head -1); eval $(asuser timeout 5 xdotool getwindowgeometry --shell $I)
    asuser timeout 5 xdotool mousemove $((X+10)) $((Y+11)) sleep 0.3 click 1; sleep 3
    M=$(asuser timeout 5 python3 /var/tmp/l2e/orwins.py qui-devices | awk '$4>200 && $5>100' | head -1)
    [ -n "$M" ] && break; echo "   menu not open yet (try $try)"; asuser timeout 5 xdotool key Escape; sleep 3
  done
  echo "   menu window: $M"
  bash $B/shot.sh $S/366-$1-menu.png
  read MW MX MY MWD MHT MC <<< "$M"
  [ -n "$MX" ] && python3 -c "from PIL import Image; im=Image.open('$S/366-$1-menu.png'); im.crop((max(0,$MX-5),max(0,$MY-5),min(im.width,$MX+$MWD+5),min(im.height,$MY+$MHT+5))).save('$S/366-$1-menu-crop.png')"
  # hover the USB row (last row of the menu) so its submenu opens
  asuser timeout 5 xdotool mousemove $((MX+200)) $((MY+MHT-25)); sleep 2.5
  asuser timeout 5 python3 /var/tmp/l2e/orwins.py qui-devices | awk '$4>100 && $5>40' | sed 's/^/   OR window: /'
  bash $B/shot.sh $S/366-$1-submenu.png
  asuser timeout 5 xdotool key Escape; sleep 0.5; asuser timeout 5 xdotool key Escape
  $U journalctl --user -u qubes-widget@qui-devices.service --since "-40s" --no-pager | grep -iE "Traceback|Error" | head -5 | sed 's/^/   journal: /'
}
for build in stock bpdlm366; do
  echo; echo "######## $build"
  bash $B/pkg.sh set $build '^qubes-desktop-linux-manager$' >/dev/null 2>&1
  bash $B/pkg.sh check $build '^qubes-desktop-linux-manager$'; rpm -q qubes-desktop-linux-manager
  grep -c "escape_markup\|markup_escape_text" /usr/lib/python3*/site-packages/qui/devices/actionable_widgets.py | sed 's/^/   markup_escape_text uses: /'
  menu_shots $build
done
echo; echo "######## restore"
bash $B/pkg.sh set stock '^qubes-desktop-linux-manager$' >/dev/null 2>&1; bash $B/pkg.sh check stock '^qubes-desktop-linux-manager$'; rpm -V qubes-desktop-linux-manager && echo "rpm -V clean"
$U systemctl --user restart qubes-widget@qui-devices.service
qvm-shutdown --wait $VM; echo "$VM shut down"
