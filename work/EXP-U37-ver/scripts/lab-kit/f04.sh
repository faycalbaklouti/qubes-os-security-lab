#!/bin/bash
set -u
K=/root/completion-20261212/EXP-U37-ver
L=$K/logs
mkdir -p "$L"
qvm-shutdown --wait --timeout 300 sd-app sd-gpg work
qvm-prefs default-mgmt-dvm qrexec_timeout 1200
echo "lab capacity before the f02 rerun: sd-app sd-gpg work shut down, default-mgmt-dvm qrexec_timeout 1200" >> "$L/f02.log"
bash "$K/run.sh" f02 sd-log main
bash "$K/run.sh" f01reg
qvm-shutdown --wait --timeout 300 sd-app sd-gpg sd-viewer work
exec >>"$L/f04.log" 2>&1
echo "lab capacity: sd-app sd-gpg sd-viewer work shut down before this stage"
echo "===== f04 $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q python3-qubesadmin qubes-usb-proxy-dom0 qubes-core-qrexec-dom0
sha256sum "$K/securedrop-usb-attach.py"
small() { qvm-prefs "$1" netvm ''; qvm-prefs "$1" default_dispvm ''; qvm-prefs "$1" memory 400; qvm-prefs "$1" maxmem 1000; qvm-prefs "$1" qrexec_timeout 600; }
qvm-create --class AppVM --template debian-13-xfce --label red sd-devices-dvm
small sd-devices-dvm
qvm-prefs sd-devices-dvm template_for_dispvms True
qvm-tags sd-devices-dvm add sd-workstation sd-journalist sd-trixie
for q in sd-devices sd-printers; do
  qvm-create --class DispVM --template sd-devices-dvm --label red "$q"
  small "$q"
  qvm-tags "$q" add sd-workstation sd-journalist sd-export-target
done
for q in sd-devices-dvm sd-devices sd-printers; do echo "$q class=$(qvm-prefs "$q" klass) template=$(qvm-prefs "$q" template) tags=[$(qvm-tags "$q" list | tr '\n' ' ')]"; done
pol=$(sha256sum /etc/qubes/policy.d/3[126]-securedrop-*.policy | sha256sum | cut -c1-16)
echo "SecureDrop policy set in place (combined hash $pol)"
nohup python3 "$K/securedrop-usb-attach.py" > "$L/f04-daemon.out" 2>&1 &
echo "daemon pid $!"
sleep 15
since=$(date '+%F %T')
timeout 600 qvm-run -p -u root sys-usb 'sh -s' < "$K/gadget.sh"
echo "gadget rc=$?"
for i in $(seq 1 90); do
  row=$(qvm-device usb list 2>/dev/null | grep -i u37v)
  echo "$(date -u +%T) ${row:-not listed yet}"
  case "$row" in *sd-devices*) break ;; esac
  sleep 10
done
echo "--- qvm-device usb list"
qvm-device usb list
echo "--- daemon output"
cat "$L/f04-daemon.out"
echo "--- journal (daemon and qrexec USB calls)"
journalctl --since "$since" --no-pager -o short-iso | grep -E "securedrop-usb-attach|qubes.USB" | tail -20
echo "--- inside sd-devices"
timeout 300 qvm-run -p -u root sd-devices 'for d in /sys/bus/usb/devices/*; do [ -f $d/product ] && echo "usb $(basename $d): $(cat $d/product)"; done; grep -B1 -A8 U37V /proc/bus/input/devices; echo "getty@tty1: $(systemctl is-active getty@tty1)"; echo "xorg log:"; grep -ih "u37v" /var/log/Xorg.0.log /home/user/.local/share/xorg/Xorg.0.log 2>/dev/null | tail -8 || true'
echo "--- key events: reader in sd-devices, then typing h e l l o from the device in sys-usb"
timeout 900 qvm-run -p -u root sd-devices 'python3 - 300' < "$K/evread.py" > "$L/f04-evread.out" 2>&1 &
RPID=$!
for i in $(seq 1 120); do grep -q -e READY -e NO_U37V "$L/f04-evread.out" && break; sleep 5; done
echo "reader state before typing: $(grep -e READY -e NO_U37V "$L/f04-evread.out" || echo not ready)"
timeout 300 qvm-run -p -u root sys-usb 'for k in 013 010 017 017 022; do printf "\000\000\\$k\000\000\000\000\000" > /dev/hidg0; sleep 0.2; printf "\000\000\000\000\000\000\000\000" > /dev/hidg0; sleep 0.2; done; echo SENT_REPORTS'
wait $RPID
cat "$L/f04-evread.out"
echo "STAGE_DONE f04 $(date -u +%FT%TZ)"
