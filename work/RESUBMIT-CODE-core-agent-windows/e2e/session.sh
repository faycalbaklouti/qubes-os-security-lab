#!/bin/bash
# Sourced by the helpers: X <command> runs <command> as the logged-in dom0 user in that user's X session.
sp=$(pgrep -u user -x xfce4-session | head -1)
SESSION_ENV=$(tr '\0' '\n' < /proc/"$sp"/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
X() { su user -s /bin/bash -c "$SESSION_ENV $*"; }
