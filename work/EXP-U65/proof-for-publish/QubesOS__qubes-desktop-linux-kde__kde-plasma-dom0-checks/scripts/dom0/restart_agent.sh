#!/bin/bash
set -u
old=$(pgrep -u user -f '^/usr/bin/python3 /usr/bin/qrexec-policy-agent')
src=$(pgrep -u user -x plasmashell | head -1)
pkill -u user -f '^/usr/bin/python3 /usr/bin/qrexec-policy-agent'; sleep 1
mapfile -d '' envs < /proc/$src/environ
cd /tmp && setsid -f runuser -u user -- env -i "${envs[@]}" /usr/bin/qrexec-policy-agent > /dev/null 2>&1 < /dev/null
for i in $(seq 1 20); do new=$(pgrep -u user -f '^/usr/bin/python3 /usr/bin/qrexec-policy-agent'); [ -n "$new" ] && break; sleep 0.5; done
sleep 3
echo "qrexec-policy-agent restarted: old pid $old, new pid $new (environment copied from plasmashell pid $src)"
