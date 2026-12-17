#!/bin/bash
# starts qubes-guid for each running test-inst-* qube, as qvm-start-daemon would (none runs in this session); runs until killed
while :; do
  xl list | awk 'NR > 1 && $1 ~ /^test-inst-/ && $1 !~ /-dm$/ {print $1, $2}' | while read -r name domid; do
    pgrep -f "^/usr/bin/qubes-guid -N $name .*-d $domid\$" >/dev/null && continue
    runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 \
      /usr/bin/qubes-guid -N "$name" -c 0xcc0000 -l 1 -q -d "$domid" < /dev/null > /dev/null 2>&1
    echo "$(date -u +%T) qubes-guid started for $name (domid $domid), exit $?"
  done
  sleep 1
done
