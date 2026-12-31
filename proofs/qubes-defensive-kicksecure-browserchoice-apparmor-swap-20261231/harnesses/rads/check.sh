#!/bin/bash
# Checks that the units named in the comment of rads' default configuration
# exist, and that the drop-ins of the display managers name the shipped unit.
#
#   check.sh TREE
#
# TREE is a checkout of rads. Prints "PASS:" and "FAIL:" lines.

TREE=$(cd "$1" && pwd)
CONF="$TREE/etc/rads.d/30_default.conf"
UNITS="$TREE/usr/lib/systemd/system"

result() {
    if [ "$1" = 0 ]; then echo "PASS: $2"; else echo "FAIL: $2"; fi
}

names=$(sed -n 's/^# sudo systemctl mask \([^ ]*\)$/\1/p' "$CONF")
[ "$(wc -w <<< "$names")" = 2 ]
result "$?" "the comment tells the user to mask two units"
for name in $names; do
    [ -f "$UNITS/$name.service" ]
    result "$?" "the unit $name that the comment tells the user to mask is shipped"
done

for dropin in "$UNITS"/*.service.d/30_rads.conf; do
    unit=$(sed -n 's/^After=\(rads-[^ ]*\)\.service$/\1/p' "$dropin")
    [ -f "$UNITS/$unit.service" ]
    result "$?" "$(basename "$(dirname "$dropin")") waits for a shipped unit"
done
