#!/bin/bash
# PR 366 notification live test on bare-metal Qubes OS 4.3.2, run under /root/e2e/LOCK and LOCK.display.
# qubes-desktop-linux-manager: official 4.3.26-1 -> 4.3.26-1.rv3n366b (v4.3.26 plus the PR's fix commits, with the GLib
# import that main already has in device_widget.py) -> official again.
# A throwaway qube publishes USB devices into its own QubesDB after the user's devices widget started.
# dom0 shows "Device available" and "Device removed" notifications, and an attach attempt from the widget's
# menu (keyboard: Up to the last device row, Right into its submenu, Return on the first target qube) shows
# the "Attaching device" and "Error" notifications. dbus-monitor records the body each notification carries,
# and the whole dom0 screen is captured while the notification is on screen.
set -u
D=/root/e2e/RV3DLM366N; L2=/root/e2e/L2; S=$D/shots${RUN_TAG:-}; mkdir -p $S $D/logs
VM=e2e-rv3dlm366n; TGT=d366n-target
PKG=qubes-desktop-linux-manager
OFFICIAL=$L2/stock/qubes-desktop-linux-manager-4.3.26-1.fc41.noarch.rpm
PATCHED=$D/rpms/qubes-desktop-linux-manager-4.3.26-1.rv3n366b.fc41.noarch.rpm
LANE=RESUBMIT-V3-desktop-linux-manager
SP=$(pgrep -u user -x xfce4-session | head -1)
SESSION_ENV="$(tr '\0' '\n' < /proc/$SP/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | tr '\n' ' ')"
asuser(){ runuser -u user -- env $SESSION_ENV "$@"; }
note(){ echo "$(date -u +%FT%TZ) $LANE $*" >> /root/e2e/SWAP.log; }
ts(){ date -u +%FT%TZ; }
in_vm(){ local i; for i in 1 2 3; do timeout 120 qvm-run -p -u root $VM "$1" && return 0; echo "   qvm-run attempt $i failed, retrying"; sleep 10; done; return 1; }
install_rpm(){ rpm -Uvh --oldpackage --replacepkgs "$1" > $D/logs/rpm-$(basename "$1").log 2>&1
  echo "   installed: $(rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} sha256hdr=%{SHA256HEADER}' $PKG | cut -c1-110)"
  echo "   markup_escape_text in the installed device_widget.py: $(grep -c markup_escape_text /usr/lib/python3*/site-packages/qui/devices/device_widget.py) line(s), in actionable_widgets.py: $(grep -c markup_escape_text /usr/lib/python3*/site-packages/qui/devices/actionable_widgets.py) line(s)"; }
MON_LOG=$D/logs/dbus-notify${RUN_TAG:-}.log
mon_lines(){ grep -c 'member=Notify' $MON_LOG; }
wait_notify(){ # wait_notify <count before> <seconds>: wait until the Notify count exceeds <count before>
  local before=$1 i; for i in $(seq 1 $(( $2 * 2 ))); do [ "$(mon_lines)" -gt "$before" ] && return 0; sleep 0.5; done; return 1; }
bodies_since(){ # bodies_since <count>: "summary -> body" of every Notify call after the first <count> (strings: app_name, app_icon, summary, body)
  awk -v skip="$1" '/member=Notify/{c++; n=0} /^ *string "/{ if (c > skip) { n++; if (n == 3) { sub(/^ *string "/, ""); sub(/"$/, ""); s = $0 } if (n == 4) { sub(/^ *string "/, ""); sub(/"$/, ""); print s " -> " $0 } } }' $MON_LOG; }
shot(){ bash $L2/shot.sh "$1" | sed 's/^/   /'; }
publish(){ # publish <port> <description> <interfaces>
  in_vm "qubesdb-write /qubes-usb-devices/$1/desc \"$2\" /qubes-usb-devices/$1/usb-ver 2 /qubes-usb-devices/$1/interfaces \"$3\" /qubes-usb-devices \"\""; }
unpublish(){ in_vm "qubesdb-rm /qubes-usb-devices/$1/; qubesdb-write /qubes-usb-devices \"\""; }
park_pointer(){ asuser timeout 5 xdotool mousemove 512 720; }
tray_icon(){ asuser timeout 5 xdotool search --onlyvisible --class qui-devices | while read -r w; do eval "$(asuser timeout 5 xdotool getwindowgeometry --shell "$w")"; [ "$WIDTH" -lt 40 ] && echo "$w"; done | head -1; }
attach_try(){ # attach_try <build>: from the widget's menu, attach the published markup device to the target qube (it fails: no hardware behind it)
  local build=$1 n icon X Y WIDTH HEIGHT SCREEN
  icon=$(tray_icon); eval "$(asuser timeout 5 xdotool getwindowgeometry --shell "$icon")"
  asuser timeout 5 xdotool mousemove $((X + 10)) $((Y + 11)) sleep 0.3 click 1; sleep 3
  asuser timeout 5 xdotool key Up; sleep 1.5; asuser timeout 5 xdotool key Right; sleep 1.5
  shot $S/366n-$build-markup-attach-row.png
  n=$(mon_lines); asuser timeout 5 xdotool key Return
  if wait_notify $n 60; then sleep 1.5; else echo "   no notification within 60 s of the attach attempt"; fi
  asuser timeout 5 xdotool key Escape; sleep 0.3; asuser timeout 5 xdotool key Escape; park_pointer; sleep 1
  shot $S/366n-$build-markup-attach-result.png
  echo "   notifications after the attach attempt (summary -> body as the daemon received it):"; bodies_since $n | sed 's/^/      /'
  echo "   dom0 lists the device as: $(qvm-device usb list 2>/dev/null | grep "$VM:1-9" | cut -c1-160)"
  qvm-device usb detach $TGT $VM:1-9 2>/dev/null && echo "   (it was attached; detached again)"
  sleep 11; }
one_device(){ # one_device <build> <tag> <port> <description> <interfaces> [attach]
  local build=$1 tag=$2 port=$3 desc=$4 ifs=$5 n
  echo "   -- $tag: description $desc (port $port)"
  park_pointer
  n=$(mon_lines); publish $port "$desc" "$ifs"
  if wait_notify $n 25; then sleep 1.2; shot $S/366n-$build-$tag-available.png; echo "   notification as the daemon received it: $(bodies_since $n | tail -1)"
  else echo "   NO 'Device available' notification within 25 s"; shot $S/366n-$build-$tag-available-missing.png; fi
  echo "   dom0 lists it as: $(qvm-device usb list 2>/dev/null | grep "$VM:$port" | cut -c1-160)"
  sleep 11
  [ "${6:-}" = attach ] && attach_try $build
  n=$(mon_lines); unpublish $port
  if wait_notify $n 25; then sleep 1.2; shot $S/366n-$build-$tag-removed.png; echo "   notification as the daemon received it: $(bodies_since $n | tail -1)"
  else echo "   NO 'Device removed' notification within 25 s"; fi
  sleep 11; }
restore(){ [ -n "${RESTORED:-}" ] && return; RESTORED=1
  echo; echo "######## restore $(ts)"
  asuser timeout 5 xdotool key Escape 2>/dev/null; asuser timeout 5 xdotool key Escape 2>/dev/null
  install_rpm $OFFICIAL
  [ "$(rpm -qp --qf '%{SHA256HEADER}' $OFFICIAL)" = "$(rpm -q --qf '%{SHA256HEADER}' $PKG)" ] && echo "   official RPM header matches the installed package" || echo "   DIFF: installed package header differs from the official RPM"
  v=$(rpm -V $PKG 2>&1); echo "   rpm -V $PKG: ${v:-clean}"
  pkill -u user -f 'dbus-monitor --session' 2>/dev/null
  asuser systemctl --user daemon-reload; asuser systemctl --user restart qubes-widget@qui-devices.service; sleep 3
  echo "   widget restarted with the official package: $(asuser systemctl --user is-active qubes-widget@qui-devices.service)"
  qvm-device usb detach $TGT $VM:1-9 2>/dev/null
  qvm-shutdown --wait $VM $TGT 2>/dev/null; qvm-remove -f $VM $TGT 2>/dev/null && echo "   $VM and $TGT removed"
  echo "   left: $(qvm-ls --raw-list | grep -cE "^($VM|$TGT)$")"
  bash $L2/ssaver.sh on | sed 's/^/   screensaver back on: /'
  note "SWAP END restored: $(rpm -q $PKG) rpm-V=${v:-clean}; throwaway qubes $VM and $TGT removed; widget restarted; LOCK and LOCK.display released (boot_id $(cat /proc/sys/kernel/random/boot_id))"; }
trap restore EXIT
echo "== $(ts) PR 366 notification live test (branch tree ${TREE:-?}; production commits backported onto v4.3.26)"
echo "host: $(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "dom0 packages: $(rpm -q $PKG xfce4-notifyd glib2 python3-qubesadmin qubes-core-dom0 | tr '\n' ' ')"
echo "notification server: $(asuser timeout 10 gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.GetServerInformation 2>&1)"
echo "capabilities: $(asuser timeout 10 gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.GetCapabilities 2>&1)"
echo "official RPM: $(rpm -qp --qf '%{SHA256HEADER}' $OFFICIAL), installed: $(rpm -q --qf '%{SHA256HEADER}' $PKG)"
echo "patched RPM: $(sha256sum $PATCHED | cut -c1-64)"
note "SWAP START: $PKG official 4.3.26-1 -> 4.3.26-1.rv3n366b (v4.3.26 plus the #366 fix commits, notification escape; GLib import added for 4.3.26) -> official; throwaway qubes $VM (publishes USB devices into its QubesDB) and $TGT (attach target), AppVMs of fedora-44-xfce without netvm; the user's qui-devices widget is restarted per build; screensaver off for the run; holding LOCK and LOCK.display (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))"
bash $L2/ssaver.sh off | sed 's/^/   screensaver off: /'
: > $MON_LOG
( asuser dbus-monitor --session "interface='org.freedesktop.Notifications',member='Notify'" >> $MON_LOG 2>&1 & )
sleep 2
for v in $VM $TGT; do
  qvm-ls --raw-list | grep -qx $v || qvm-create -q --class AppVM --template fedora-44-xfce --label red $v
  qvm-prefs $v netvm ''; qvm-prefs $v maxmem 800
  qvm-check -q --running $v 2>/dev/null || { qvm-start -q $v || { echo "$v start failed"; exit 1; }; sleep 15; }
done
echo "   $VM: $(in_vm 'cat /etc/fedora-release; qubesdb-read /name; rpm -q qubes-usb-proxy')"
echo "   running qubes: $(qvm-ls --raw-list --running | tr '\n' ' ')"
shot $S/366n-0-desktop-at-start.png
for build in official patched official-again; do
  echo; echo "######## $build $(ts)"
  case $build in patched) install_rpm $PATCHED ;; *) install_rpm $OFFICIAL ;; esac
  asuser systemctl --user daemon-reload; asuser systemctl --user restart qubes-widget@qui-devices.service; sleep 12
  echo "   widget qui-devices: $(asuser systemctl --user is-active qubes-widget@qui-devices.service), pid $(pgrep -u user -f 'qui.devices' | head -1)"
  one_device $build markup 1-9 'dead:beef <b><u>FAKE\x20DOM0</u></b> Disk SER123' ':080650:' attach
  one_device $build amp 1-10 '046a:002a Cherry Receiver SER456' ':030102:'
  one_device $build plain 1-11 '0781:5583 SanDisk Ultra\x20Fit SER789' ':080650:'
  echo "   widget journal (last 5 min):"; asuser journalctl --user -u qubes-widget@qui-devices.service --since "-300s" --no-pager 2>/dev/null | grep -E "Traceback|Error|Failed|WARNING|CRITICAL" | cut -c1-200 | head -6 | sed 's/^/      /'
done
echo; echo "######## end $(ts)"
