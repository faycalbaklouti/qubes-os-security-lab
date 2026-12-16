#!/bin/bash
sp=$(pgrep -u user -x xfce4-session | head -1)
envs=$(tr '\0' '\n' < /proc/$sp/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
su user -s /bin/bash -c "$envs $1"
