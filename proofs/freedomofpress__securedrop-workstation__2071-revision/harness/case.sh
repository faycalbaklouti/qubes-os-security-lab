#!/bin/bash
# One run of "securedrop-submission-key export --target usb" in a dom0 terminal on :0,
# picking SEL in vault's real qubes.SelectDirectory dialog with xdotool.
# usage: case.sh ARM NAME MODE SEL [ANSWER] [SHOT_DIALOG]
#   MODE=type: Ctrl+L, type SEL, Return.  MODE=open: stop once the dialog is up (finish by hand).
set -u
ARM=$1 NAME=$2 MODE=$3 SEL=${4:-} ANSWER=${5:-} SHOT_DIALOG=${6:-}
T=/tmp/run-ts; S=$T/shots
U=(sudo -u user env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus)
X() { "${U[@]}" timeout 40 xdotool "$@"; }
shot() { "${U[@]}" timeout 30 python3 $T/shot.py "$S/$1.png" && echo "SHOT $S/$1.png"; }
waitfor() { timeout "$2" bash -c "until grep -q -- '$1' '$TS' 2>/dev/null; do sleep 0.3; done"; }
TS=$T/$ARM-$NAME.ts
rm -f "$TS"
echo "=== $ARM $NAME: select '$SEL' ($(date -u +%FT%TZ), sha256 $(sha256sum /usr/bin/securedrop-submission-key | cut -c1-16))"
"${U[@]}" setsid timeout 900 xfce4-terminal --disable-server --geometry 104x20 --title "SDW $ARM $NAME" \
  -x bash -c "echo '\$ securedrop-submission-key export --target usb'; script -q -f -e -c 'securedrop-submission-key export --target usb' '$TS'; rc=\$?; echo EXIT_CODE=\$rc | tee -a '$TS'; read -r _" >/dev/null 2>&1 &
TW=$(X search --sync --name "^SDW $ARM $NAME\$" | head -1)
X windowactivate --sync "$TW"
waitfor 'press Enter' 30 || { echo "NO PROMPT"; exit 1; }
X key Return
DW=$(X search --sync --onlyvisible --name '^Qubes$' | head -1)
[ -n "$DW" ] || { echo "NO DIALOG"; exit 1; }
echo "terminal win=$TW dialog win=$DW ($("${U[@]}" timeout 10 xprop -id "$DW" _QUBES_VMNAME))"
X windowactivate --sync "$DW"
sleep 1
if [ "$MODE" = open ]; then shot "$ARM-$NAME-dialog"; echo "LEFT OPEN"; exit 0; fi
X key ctrl+l
X type --delay 60 "$SEL"
sleep 1
[ -n "$SHOT_DIALOG" ] && shot "$ARM-$NAME-dialog"
X key Return
timeout 60 bash -c "until grep -q -e 'Pick another folder' -e EXIT_CODE '$TS' 2>/dev/null; do sleep 0.3; done"
if grep -q 'Pick another folder' "$TS" && ! grep -q EXIT_CODE "$TS"; then
  X windowactivate --sync "$TW"
  X type --delay 60 "$ANSWER"
  X key Return
fi
waitfor EXIT_CODE 90 || echo "NO EXIT_CODE"
sleep 1
shot "$ARM-$NAME"
X windowactivate --sync "$TW"
X key Return
echo "--- typescript ($TS)"
cat -v "$TS"
echo
