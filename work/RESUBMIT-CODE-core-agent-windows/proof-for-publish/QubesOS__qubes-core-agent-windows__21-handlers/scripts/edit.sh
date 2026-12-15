#!/bin/bash
# edit.sh <run dir> <title part> <text> <txt|docx|close>: with real input through the Qubes GUI, click the title bar of the
# Windows window whose title has <title part>, then type <text>, save and close it (close: only close). Caller holds LOCK.display.
R=$1; T=$2; TEXT=$3; KIND=$4
D=/root/e2e/RESUBMIT-CODE-core-agent-windows
. $D/session.sh
ev() { echo "$(date -u +%FT%T.%3NZ) $*" | tee -a $R/events.log; }
rect=$(bash $D/wrun.sh user $D/ps/winrect.ps1 "$T" | grep '^RECT' | head -1)
ev "window for '$T': $rect"
read -r _ l t _ _ _ <<< "$rect"
if [ "$l" = none ] || [ -z "$l" ]; then ev "no window to $KIND"; exit 1; fi
wid=$(X "timeout 5 xdotool search --onlyvisible --name 'Windows Desktop'" | head -1)
pos=$(X "timeout 5 xdotool getwindowgeometry $wid" | sed -n 's/.*Position: \([0-9]*\),\([0-9]*\).*/\1 \2/p')
read -r ox oy <<< "$pos"
# Input only into the Windows qube's window: without it on the screen, keys would reach dom0's desktop.
if [ -z "$wid" ] || [ -z "$ox" ]; then ev "no Windows Desktop window on the dom0 screen; no input sent"; exit 1; fi
cx=$((ox + l + 140)); cy=$((oy + t + 14))
ev "click 1 at $cx,$cy (title bar, desktop window at $ox,$oy)"; X "timeout 5 xdotool mousemove --sync $cx $cy click 1"; sleep 1
active=$(X "timeout 5 xdotool getactivewindow getwindowname")
case "$active" in *"Windows Desktop"*) ;; *) ev "focus is on '$active', not the Windows qube; no keys sent"; exit 1;; esac
if [ "$KIND" != close ]; then
  ev "key ctrl+End"; X "timeout 5 xdotool key ctrl+End"
  ev "type '$TEXT'"; X "timeout 30 xdotool type --delay 60 '$TEXT'"
  ev "key ctrl+s"; X "timeout 5 xdotool key ctrl+s"; sleep 3
  bash $D/shot.sh $R/screen-edited-$KIND.png | tail -1
fi
ev "key alt+F4"; X "timeout 5 xdotool key alt+F4"; sleep 2
