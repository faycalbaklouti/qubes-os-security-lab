#!/bin/sh
# Lane QUBSD-14: live xephyr-xclip paste-gate test on FreeBSD 14.5.
# Host X server :0 (Xvfb + bspwm), two Xephyr nests :11 (source) and :12 (paste target).
# Usage: sh clip-test.sh main|fix   (runs /root/xephyr-xclip.<arg>)
T=$1
BIN=/root/xephyr-xclip.$T
export DISPLAY=:0
if ! xdpyinfo >/dev/null 2>&1 && ! xprop -root >/dev/null 2>&1; then
  Xvfb :0 -screen 0 1280x800x24 >/dev/null 2>&1 &
  sleep 2
  bspwm >/dev/null 2>&1 &
  sleep 1
fi
for n in 11 12; do
  pgrep -f "Xephyr :$n" >/dev/null || { Xephyr :$n -screen 600x400 >/dev/null 2>&1 & }
done
sleep 2
W11=$(xdotool search --name "Xephyr on :11" | head -1)
W12=$(xdotool search --name "Xephyr on :12" | head -1)

paste_try() {   # $1 = label, $2 = keys sent before the request (xdotool key args, "-" = none)
  pkill -f "xephyr-xclip\." ; pkill -x xclip ; sleep 0.5
  rm -f /tmp/xephyr-xclip.log
  $BIN ; sleep 1
  xdotool windowactivate --sync $W11 ; sleep 0.5
  printf 'SECRET-from-nest-11' | xclip -selection clipboard -display :11 ; sleep 0.5
  xdotool windowactivate --sync $W12 ; sleep 0.5
  case "$2" in
    -) : ;;
    *) for k in $2 ; do case $k in final:*) break ;; esac ; xdotool key $k ; sleep 0.3 ; done ;;
  esac
  last=$(echo "$2" | tr ' ' '\n' | sed -n 's/^final://p')
  if [ "$last" ] ; then
    xdotool key $last ; got=$(timeout 3 xclip -o -selection clipboard -display :12 2>&1)
  else
    got=$(timeout 3 xclip -o -selection clipboard -display :12 2>&1)
  fi
  case "$got" in SECRET-from-nest-11) r=PASTE_SERVED ;; *) r="denied ($got)" ;; esac
  echo "[$T] $1: $r"
}

echo "== $T: $(sha256 -q $BIN) $BIN"
for i in 1 2 3; do
  paste_try "no key pressed                     " "-"
  paste_try "Ctrl+V (normal paste)              " "final:ctrl+v"
  paste_try "Shift+Insert (normal paste)        " "final:shift+Insert"
  paste_try "plain v, Ctrl never pressed        " "final:v"
  paste_try "Ctrl pressed+released, then plain v" "ctrl final:v"
  paste_try "Shift pressed+released, then Insert" "shift final:Insert"
done
pkill -f "xephyr-xclip\." ; pkill -x xclip
