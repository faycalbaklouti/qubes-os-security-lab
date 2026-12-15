#!/bin/bash
D=/srv/lanes/$1
[ -n "$1" ] && [ -d "$D" ] || exit 2
pids=""
for p in $(pgrep -f '^/root/.omo/binary-runtime/5.1.107/omo'); do
  [ "$(readlink /proc/$p/cwd 2>/dev/null)" = "$D" ] || continue
  if tr '\0' ' ' < /proc/$p/cmdline | grep -q -E -- '--mode rpc| -p '; then
    echo "live agent $p in $D"
    exit 1
  fi
  pids="$pids $p"
done
for p in $(pgrep -x python3); do
  if tr '\0' ' ' < /proc/$p/cmdline | grep -q -- "run_lane_rpc.py $1 "; then
    echo "live driver $p for $1"
    exit 1
  fi
done
for p in $pids; do
  echo "stopping leftover $p: $(tr '\0' ' ' < /proc/$p/cmdline | cut -c1-120)"
  kill "$p" 2>/dev/null
done
exit 0
