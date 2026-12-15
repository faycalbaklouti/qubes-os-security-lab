#!/bin/bash
# Runs in dom0 as root; one step of "securedrop-submission-key export --target usb" on :0, driven like a user:
#   step.sh start ARM NAME     open a terminal, run the command, press Enter, wait for vault's folder dialog
#   step.sh nav PATH           in the dialog: Home, Ctrl+L, type PATH, Enter (opens the folder)
#   step.sh type PATH          like nav, without Enter (shows what GTK's completion made of PATH)
#   step.sh key KEY            send one key to the dialog, then capture the screen
#   step.sh click X Y          click in the dialog (e.g. a folder row), then capture the screen
#   step.sh ok ARM NAME [ANS]  click OK, answer the re-prompt with ANS, capture the result, close the terminal
#   step.sh finish ARM NAME [ANS]  the same without clicking OK (the dialog already returned the folder)
set -u
T=/tmp/run-ts
U=(sudo -u user env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus)
X() { "${U[@]}" timeout 40 xdotool "$@"; }
shot() { "${U[@]}" timeout 30 python3 $T/shot.py "$T/shots/$1.png" && echo "SHOT $T/shots/$1.png"; }
dialog() { X search --onlyvisible --name '^Qubes$' | head -1; }
case "$1" in
start)
  TS=$T/$2-$3.ts; rm -f "$TS"
  echo "=== $2 $3 ($(date -u +%FT%TZ), /usr/bin/securedrop-submission-key sha256 $(sha256sum /usr/bin/securedrop-submission-key | cut -c1-16))"
  "${U[@]}" setsid timeout 900 xfce4-terminal --disable-server --geometry 104x20 --title "SDW $2 $3" \
    -x bash -c "echo '\$ securedrop-submission-key export --target usb'; script -q -f -e -c 'securedrop-submission-key export --target usb' '$TS'; rc=\$?; echo EXIT_CODE=\$rc | tee -a '$TS'; read -r _" >/dev/null 2>&1 < /dev/null &
  TW=$(X search --sync --name "^SDW $2 $3\$" | head -1)
  X windowactivate --sync "$TW"
  timeout 30 bash -c "until grep -q 'press Enter' '$TS' 2>/dev/null; do sleep 0.3; done" || { echo "NO PROMPT"; exit 1; }
  X key Return
  DW=$(X search --sync --onlyvisible --name '^Qubes$' | head -1)
  echo "terminal win=$TW dialog win=$DW ($("${U[@]}" timeout 10 xprop -id "$DW" _QUBES_VMNAME))"
  ;;
nav|type)
  DW=$(dialog); X windowactivate --sync "$DW"
  X mousemove --sync 67 115 click 1
  sleep 1
  X key ctrl+l
  X type --delay 80 "$2"
  sleep 1
  [ "$1" = nav ] && X key Return
  sleep 2
  shot nav
  ;;
key)
  DW=$(dialog); X windowactivate --sync "$DW"
  X key "$2"
  sleep 2
  shot nav
  ;;
click)
  DW=$(dialog); X windowactivate --sync "$DW"
  X mousemove --sync "$2" "$3" click 1
  sleep 1
  shot click
  ;;
ok|finish)
  TS=$T/$2-$3.ts
  if [ "$1" = ok ]; then
    cp "$T/shots/nav.png" "$T/shots/$2-$3-dialog.png" 2>/dev/null
    DW=$(dialog); X windowactivate --sync "$DW"
    X mousemove --sync 975 745 click 1
  fi
  timeout 60 bash -c "until grep -q -e 'Pick another folder' -e EXIT_CODE '$TS'; do sleep 0.3; done"
  TW=$(X search --name "^SDW $2 $3\$" | head -1)
  if grep -q 'Pick another folder' "$TS" && ! grep -q EXIT_CODE "$TS"; then
    X windowactivate --sync "$TW"; X type --delay 80 "${4:-n}"; X key Return
  fi
  timeout 90 bash -c "until grep -q EXIT_CODE '$TS'; do sleep 0.3; done" || echo "NO EXIT_CODE"
  sleep 1
  shot "$2-$3"
  X windowactivate --sync "$TW"; X key Return
  echo "--- typescript $TS"; cat -v "$TS"; echo
  ;;
esac
