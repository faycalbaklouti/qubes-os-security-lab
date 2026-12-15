#!/bin/bash
source /root/e2e/rcdlm/common.sh
VM=test-usb
S=$W/shots/366c
T=/var/tmp/rcdlm
mkdir -p $S $T
cp $W/orwins.py $T/orwins.py
chmod 755 $T
chmod 644 $T/orwins.py
hdr "qubes-desktop-linux-manager#366 revision 7a335589, run 3: patched build only (submenu headers), and which block parent ids reach dom0's device list"
note "START: throwaway qube $VM (AppVM of fedora-44-xfce, no netvm); $PKG official 4.3.26 -> 4.3.26-1.pr366 test build -> official (boot_id $(cat /proc/sys/kernel/random/boot_id))"
echo "   official RPM: $(rpm -qp --qf '%{SHA256HEADER}' $OFFICIAL 2>/dev/null), installed: $(rpm -q --qf '%{SHA256HEADER}' $PKG)"
screen_unlock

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
sleep 15
LOOP=$(in_vm 'truncate -s 16M /root/test.img; losetup -f --show /root/test.img' | xargs basename)
echo "   block device in $VM: $LOOP"
for parent in '<b>FAKE' 'FAKE&CO' 'a/b' 'sda'; do
  in_vm "qubesdb-write /qubes-block-devices/$LOOP/parent '$parent'; qubesdb-write /qubes-block-devices ''"
  sleep 4
  echo "   parent id '$parent': qvm-device block list $VM -> $(qvm-device block list $VM 2>&1 | head -2 | tr -s ' ' | tr '\n' ' ')"
done
in_vm "qubesdb-write /qubes-block-devices/$LOOP/parent '<b>FAKE'; qubesdb-write /qubes-block-devices ''"

publish_usb() {
  in_vm 'qubesdb-write /qubes-usb-devices/1-9/desc "dead:beef <span\x20foreground=\"red\"\x20size=\"xx-large\"><b>FAKE\x20DOM0</b></span> Disk SER123" /qubes-usb-devices/1-9/usb-ver 2 /qubes-usb-devices/1-9/interfaces ":080650:" /qubes-usb-devices/1-10/desc "046a:002a Cherry Receiver SER456" /qubes-usb-devices/1-10/usb-ver 2 /qubes-usb-devices/1-10/interfaces ":030102:" /qubes-usb-devices ""'
}

echo
echo "######## patched"
install_rpm $W/rpms/qubes-desktop-linux-manager-4.3.26-1.pr366.fc41.noarch.rpm
asuser systemctl --user daemon-reload
asuser systemctl --user restart qubes-widget@qui-devices.service
sleep 15
publish_usb
sleep 8
qvm-device usb list | grep "$VM" | sed 's/^/      /'
icon=$(asuser timeout 5 xdotool search --onlyvisible --class qui-devices | while read -r w; do eval "$(asuser timeout 5 xdotool getwindowgeometry --shell "$w")"; [ "$WIDTH" -lt 40 ] && echo "$w"; done | head -1)
eval "$(asuser timeout 5 xdotool getwindowgeometry --shell "$icon")"
asuser timeout 5 xdotool mousemove $((X + 10)) $((Y + 11)) sleep 0.3 click 1
sleep 3
M=$(asuser timeout 5 python3 $T/orwins.py qui-devices | awk '$4>200 && $5>100' | head -1)
echo "   menu window: $M"
shot $S/366c-patched-menu.png
read -r MW MX MY MWD MHT _ <<< "$M"
i=0
last=""
open=0
for y in $(seq $((MY + 12)) 22 $((MY + MHT - 8))); do
  [ $open = 1 ] && asuser timeout 5 xdotool key Escape && sleep 0.7
  asuser timeout 5 xdotool mousemove $((MX + 40)) "$y"
  sleep 1.8
  sub=$(asuser timeout 5 python3 $T/orwins.py qui-devices | awk -v m="$MW" '$1!=m && $4>100 && $5>40' | head -1)
  open=0
  [ -z "$sub" ] && continue
  open=1
  asuser timeout 20 xfce4-screenshooter -f -s /tmp/rcdlm-step.png
  read -r _ SX SY SW SH _ <<< "$sub"
  h=$(python3 -c "from PIL import Image; import hashlib; im=Image.open('/tmp/rcdlm-step.png').crop(($SX,$SY,$SX+$SW,$SY+$SH)); print(hashlib.sha1(im.tobytes()).hexdigest()[:12])")
  if [ "$h" != "$last" ]; then
    i=$((i + 1))
    mv /tmp/rcdlm-step.png $S/366c-patched-sub$i.png
    echo "   submenu $i (pointer y=$y): $sub"
    last=$h
  fi
done
asuser timeout 5 xdotool key Escape
sleep 0.5
asuser timeout 5 xdotool key Escape
W_PID=$(asuser systemctl --user show -p MainPID --value qubes-widget@qui-devices.service)
echo "   widget pid $W_PID; its journal lines with 'Failed to set text': $(asuser journalctl --user _PID=$W_PID --no-pager | grep -c 'Failed to set text')"

echo
echo "######## end"
install_rpm $OFFICIAL
rpm -V $PKG && echo "   rpm -V $PKG: clean"
asuser systemctl --user daemon-reload
asuser systemctl --user restart qubes-widget@qui-devices.service
qvm-shutdown --wait $VM
qvm-remove -f $VM > /dev/null && echo "   $VM removed"
rm -rf $T
screen_restore
note "END: $PKG official 4.3.26 restored (rpm -V clean), qui-devices restarted, throwaway qube $VM removed"
