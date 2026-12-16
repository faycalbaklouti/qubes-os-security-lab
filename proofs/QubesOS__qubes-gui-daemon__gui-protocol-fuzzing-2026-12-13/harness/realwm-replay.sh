#!/bin/bash
# gui-fuzz: replay inputs against the real dom0 window manager (xfwm4 from the Qubes R4.3 dom0
# repository) on Xvfb.  usage: realwm-replay.sh <tag> <build-kind> <file...>
TAG=$1; KIND=$2; shift 2
ID=realwm-$$
. /work/harness/worker-common.sh
set_variant verbose
export U22_BUILD=$KIND U22_REALWM=1
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) $(cat /opt/shipped/xfwm4-version.txt | head -1)"
for F in "$@"; do
  start_x
  dbus-run-session -- xfwm4 --compositor=off --sm-client-disable > /tmp/xfwm4-$$.log 2>&1 &
  WM=$!
  for i in $(seq 1 100); do xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q "window id" && break; sleep 0.1; done
  echo "=== $F on $TAG; window manager: $(xprop -root _NET_SUPPORTING_WM_CHECK | cut -c1-70) $(xprop -id $(xprop -root _NET_SUPPORTING_WM_CHECK | grep -o "0x[0-9a-f]*") _NET_WM_NAME 2>/dev/null | cut -c1-60)"
  timeout 120 /work/build/$TAG/guid_fuzz -detect_leaks=0 -timeout=60 "$F" 2>&1 | grep -E "U22-ASSERT|deadly|Executed|XMoveResizeWindow local|process_xevent_configure\(synth|process_xevent_reparent|Created|force_on_screen" | cut -c1-240
  echo "exit=${PIPESTATUS[0]}"
  kill $WM 2>/dev/null; wait $WM 2>/dev/null
  stop_x
done
