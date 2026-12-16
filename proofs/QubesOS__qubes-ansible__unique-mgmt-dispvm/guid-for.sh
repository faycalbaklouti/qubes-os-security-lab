#!/bin/sh
name=$1
i=0
until qvm-check --running "$name" >/dev/null 2>&1; do
    i=$((i + 1))
    [ "$i" -gt 600 ] && { echo "guid-for: $name did not start"; exit 1; }
    sleep 1
done
sleep 10
if pgrep -f "qubes-guid -N $name " >/dev/null; then
    echo "guid-for: a qubes-guid for $name is already running"
    exit 0
fi
domid=$(xl domid "$name")
spid=$(pgrep -u user -x xfce4-session | head -n 1)
xa=$(tr '\0' '\n' < "/proc/$spid/environ" | sed -n 's/^XAUTHORITY=//p')
echo "guid-for: starting qubes-guid for $name (domid $domid)"
exec sudo -u user env DISPLAY=:0 XAUTHORITY="$xa" /usr/bin/qubes-guid -N "$name" -c 0xcc0000 -l 1 -q -d "$domid"
