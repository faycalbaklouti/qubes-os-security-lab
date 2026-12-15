#!/bin/bash
source /root/e2e/rcdlm/common.sh
VM=test-usb
S=$W/shots/366
T=/var/tmp/rcdlm
mkdir -p $S $T
cp $W/orwins.py $T/orwins.py
chmod 755 $T
chmod 644 $T/orwins.py
hdr "qubes-desktop-linux-manager#366 revision 7a335589 (production code identical to the PR head cc17bfb), backported onto v4.3.26 as c9c3b3ed"
note "START: throwaway qube $VM (AppVM of fedora-44-xfce, no netvm), dom0:mic attached to it; $PKG official 4.3.26 -> 4.3.26-1.pr366 test build -> official; the user's qui-devices widget is restarted per build (boot_id $(cat /proc/sys/kernel/random/boot_id))"
echo "   official RPM: $(rpm -qp --qf '%{SHA256HEADER}' $OFFICIAL 2>/dev/null), installed: $(rpm -q --qf '%{SHA256HEADER}' $PKG)"
screen_unlock
shot $S/366-screen-before.png

in_vm() {
  local i
  for i in 1 2 3; do
    timeout 120 qvm-run -p -u root $VM "$1" && return 0
    echo "   qvm-run attempt $i failed, retrying"
    sleep 10
  done
  return 1
}

qvm-create -q --class AppVM --template fedora-44-xfce --label red $VM
qvm-prefs $VM netvm ''
qvm-prefs $VM maxmem 800
qvm-start -q $VM
sleep 20
in_vm 'top -b -n 1 | head -n 12' | sed 's/^/   top: /'
LOOP=$(in_vm 'truncate -s 16M /root/test.img; losetup -f --show /root/test.img' | xargs basename)
in_vm "qubesdb-write /qubes-block-devices/$LOOP/parent '<u><i>FAKE</i></u>'; qubesdb-write /qubes-block-devices ''"
sleep 4
echo "   $VM block device $LOOP, parent id written as <u><i>FAKE</i></u>:"
qvm-device block list | grep "$VM" | sed 's/^/      /'

publish_usb() {
  in_vm 'qubesdb-write /qubes-usb-devices/1-9/desc "dead:beef <span\x20foreground=\"red\"\x20size=\"xx-large\"><b>FAKE\x20DOM0</b></span> Disk SER123" /qubes-usb-devices/1-9/usb-ver 2 /qubes-usb-devices/1-9/interfaces ":080650:" /qubes-usb-devices/1-10/desc "046a:002a Cherry Receiver SER456" /qubes-usb-devices/1-10/usb-ver 2 /qubes-usb-devices/1-10/interfaces ":030102:" /qubes-usb-devices ""'
}
remove_usb() {
  in_vm 'qubesdb-rm /qubes-usb-devices/1-9/ /qubes-usb-devices/1-10/; qubesdb-write /qubes-usb-devices ""'
}

publish_usb
sleep 6
MARKUP_ID=$(python3 -c "
import qubesadmin
app = qubesadmin.Qubes()
for d in app.domains['$VM'].devices['usb']:
    if d.port_id == '1-9':
        print(f'usb:{d.port}:{d.device_id}')
")
qvm-features $VM device-attach-with-mic "$MARKUP_ID"
echo "   $VM feature device-attach-with-mic = $(qvm-features $VM device-attach-with-mic)"
qvm-device mic attach $VM dom0:mic && echo "   dom0:mic attached to $VM" || echo "   dom0:mic attach failed"
qvm-device mic list | sed 's/^/      /'
remove_usb
sleep 4

menu_walk() {
  local tag=$1 i=0 last="" y sub h icon M
  asuser systemctl --user daemon-reload
  asuser systemctl --user restart qubes-widget@qui-devices.service
  sleep 15
  echo "   widget qui-devices: $(asuser systemctl --user is-active qubes-widget@qui-devices.service)"
  publish_usb
  sleep 8
  echo "   USB devices published after the widget started:"
  qvm-device usb list | grep "$VM" | sed 's/^/      /'
  icon=$(asuser timeout 5 xdotool search --onlyvisible --class qui-devices | while read -r w; do eval "$(asuser timeout 5 xdotool getwindowgeometry --shell "$w")"; [ "$WIDTH" -lt 40 ] && echo "$w"; done | head -1)
  eval "$(asuser timeout 5 xdotool getwindowgeometry --shell "$icon")"
  asuser timeout 5 xdotool mousemove $((X + 10)) $((Y + 11)) sleep 0.3 click 1
  sleep 3
  M=$(asuser timeout 5 python3 $T/orwins.py qui-devices | awk '$4>200 && $5>100' | head -1)
  echo "   menu window: $M"
  shot $S/366-$tag-menu.png
  read -r MW MX MY MWD MHT _ <<< "$M"
  if [ -n "$MHT" ]; then
    for y in $(seq $((MY + 12)) 22 $((MY + MHT - 8))); do
      asuser timeout 5 xdotool mousemove $((MX + 150)) "$y"
      sleep 1.5
      sub=$(asuser timeout 5 python3 $T/orwins.py qui-devices | awk -v m="$MW" '$1!=m && $4>100 && $5>40' | head -1)
      [ -z "$sub" ] && continue
      asuser timeout 20 xfce4-screenshooter -f -s /tmp/rcdlm-step.png
      read -r _ SX SY SW SH _ <<< "$sub"
      h=$(python3 -c "from PIL import Image; import hashlib; im=Image.open('/tmp/rcdlm-step.png').crop(($SX,$SY,$SX+$SW,$SY+$SH)); print(hashlib.sha1(im.tobytes()).hexdigest()[:12])")
      if [ "$h" != "$last" ]; then
        i=$((i + 1))
        mv /tmp/rcdlm-step.png $S/366-$tag-sub$i.png
        echo "   submenu $i (pointer y=$y): $sub"
        last=$h
      fi
    done
  fi
  asuser timeout 5 xdotool key Escape
  sleep 0.5
  asuser timeout 5 xdotool key Escape
  asuser journalctl --user -u qubes-widget@qui-devices.service --since "-150s" --no-pager | grep -E "Traceback|Error|Failed to set text" | cut -c1-200 | head -6 | sed 's/^/   journal: /'
  remove_usb
  sleep 4
}

for build in official patched official-again; do
  echo
  echo "######## $build"
  case $build in
    patched) install_rpm $W/rpms/qubes-desktop-linux-manager-4.3.26-1.pr366.fc41.noarch.rpm ;;
    *) install_rpm $OFFICIAL ;;
  esac
  echo "   markup_escape_text calls in actionable_widgets.py: $(grep -c markup_escape_text /usr/lib/python3*/site-packages/qui/devices/actionable_widgets.py)"
  menu_walk $build
done
echo
echo "######## end"
rpm -V $PKG && echo "   rpm -V $PKG: clean"
qvm-device mic detach $VM dom0:mic && echo "   dom0:mic detached"
asuser systemctl --user daemon-reload
asuser systemctl --user restart qubes-widget@qui-devices.service
qvm-shutdown --wait $VM
qvm-remove -f $VM > /dev/null && echo "   $VM removed"
rm -rf $T
screen_restore
note "END: $PKG official 4.3.26 restored (rpm -V clean), dom0:mic detached, qui-devices restarted, throwaway qube $VM removed"
