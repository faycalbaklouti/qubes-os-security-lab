#!/bin/bash
# usage: screen.sh set WxH | restore   (dom0 :0, run while holding LOCK.display)
X="sudo -u user DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority timeout 20 xrandr"
OUT=$($X --query | awk '/ connected/{print $1; exit}')
case "$1" in
  set)
    W=${2%x*}; H=${2#*x}; NAME="TBF${W}x${H}"
    if $X --query | awk -v m="$2" '$1==m {f=1} END {exit !f}'; then
      $X --output "$OUT" --mode "$2" || exit 2
      $X --query | grep -q "current $W x $H" || { echo "screen is not ${W}x${H}"; exit 2; }
      $X --query | grep -E "^Screen| connected"
      exit 0
    fi
    if [ "$2" = 1920x1080 ]; then
      ML="138.50 1920 1968 2000 2080 1080 1083 1088 1111 +hsync -vsync"
    else
      GEN=$(command -v cvt || command -v gtf)
      ML=$($GEN "$W" "$H" 60 | awk '/Modeline/{for(i=3;i<=NF;i++) printf "%s ", $i}')
    fi
    [ -n "$ML" ] || { echo "no modeline generator"; exit 2; }
    $X --newmode "$NAME" $ML 2>/dev/null || true
    $X --addmode "$OUT" "$NAME" 2>/dev/null || true
    $X --output "$OUT" --mode "$NAME" || exit 2
    $X --query | grep -q "current $W x $H" || { echo "screen is not ${W}x${H}"; exit 2; } ;;
  restore)
    $X --output "$OUT" --mode 1024x768
    for m in $($X --query | awk '/^ *TBF[0-9]+x[0-9]+/{print $1}'); do $X --delmode "$OUT" "$m"; $X --rmmode "$m"; done ;;
esac
$X --query | grep -E "^Screen| connected"
