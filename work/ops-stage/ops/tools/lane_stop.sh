#!/bin/bash
set -u
L=${1:-}
D=/srv/lanes/$L
[ -n "$L" ] && [ -d "$D" ] || { echo "no lane dir $D"; exit 2; }
roots=""
for p in /proc/[0-9]*; do
  pid=${p#/proc/}
  [ "$pid" = "$$" ] && continue
  [ "$(readlink "$p/cwd" 2>/dev/null)" = "$D" ] || continue
  case "$(tr '\0' ' ' < "$p/cmdline" 2>/dev/null)" in "/bin/bash /srv/lanes/run_lane2.sh "*) continue ;; esac
  roots="$roots $pid"
done
for p in $(pgrep -x python3); do
  tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null | grep -q "^python3 /srv/lanes/run_lane_rpc.py $L " && roots="$roots $p"
done
all=""
add_tree() {
  all="$all $1"
  for k in $(ps -o pid= --ppid "$1"); do add_tree "$k"; done
}
for r in $roots; do add_tree "$r"; done
all=$(printf '%s\n' $all | sort -un | grep -v -x "$$" | tr '\n' ' ')
if [ -z "${all// /}" ]; then
  echo "nothing running for $L"
  exit 0
fi
for p in $all; do
  echo "stop $p ppid=$(awk '{print $4}' "/proc/$p/stat" 2>/dev/null) $(tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null | cut -c1-110)"
done
kill $all 2>/dev/null
sleep 5
left=""
for p in $all; do [ -d "/proc/$p" ] && left="$left $p"; done
if [ -n "$left" ]; then
  echo "SIGKILL:$left"
  kill -9 $left 2>/dev/null
fi
echo "stopped $(echo $all | wc -w) processes for $L"
