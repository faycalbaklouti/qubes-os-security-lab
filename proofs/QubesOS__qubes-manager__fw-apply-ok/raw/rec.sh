#!/bin/bash
# runs as the desktop user: grab the whole root window of :0 about twice a second
while [ -e /tmp/k3frames/.rec ]; do
    t=$(date +%s.%3N)
    timeout 5 /usr/bin/gm import -window root png:/tmp/k3frames/$t.png
    sleep 0.35
done
